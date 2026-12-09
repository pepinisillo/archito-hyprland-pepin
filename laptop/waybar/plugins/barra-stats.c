/*
 * barra-stats: módulo CFFI de waybar.
 *
 * Muestra un icono; al entrar el cursor aparece al instante una lista con
 * estadísticas del sistema (sin el retraso de los tooltips de GTK) y se quita
 * al salir. Solo mide mientras el cursor está encima: primero a los 0 s,
 * luego a los 0.5 s (para CPU/red) y después cada 2 s.
 *
 * Config (waybar):
 *   "cffi/sistema": {
 *       "module_path": "~/.config/waybar/plugins/barra-stats.so",
 *       "icon":   "/ruta/al/icono.png",
 *       "script": "/ruta/a/barra-stats.py",   // línea 2 de su salida = Pango markup
 *       "size":   "16"
 *   }
 *
 * Opcionales (para iconos que cambian, p. ej. batería o volumen):
 *   "interval":       "10"     // corre el script cada N s y usa la línea 1 como icono
 *   "on-click":       "cmd"    // comandos de shell (sh -c)
 *   "on-click-right": "cmd"
 *   "on-scroll-up":   "cmd"
 *   "on-scroll-down": "cmd"
 *   "margin":         "6"      // espacio a cada lado del icono (px)
 *
 * Compilar:  ~/.config/waybar/plugins/build.sh
 */
#include <gtk/gtk.h>
#include <string.h>

#include "waybar_cffi_module.h"

const size_t wbcffi_version = 2;

typedef struct {
  GtkWidget *evbox;
  GtkWidget *popup;
  GtkWidget *label;
  gchar *script;
  GtkWidget *img;
  gint tam;
  gchar *icono;         /* ruta del icono mostrado */
  guint timer_icono;
  gchar *cmd[4];        /* click, click derecho, scroll arriba, scroll abajo */
  gboolean conectado;   /* ya escucha los eventos de la barra */
  guint timer;
  gint64 t_mostrar;     /* cuándo apareció la lista (µs) */
  gboolean falso_usado; /* ya se ignoró el "leave" falso de esta vez */
  gboolean dentro;
} Inst;

/* waybar pasa los valores de config como JSON: los strings vienen con comillas */
static gchar *valor(const char *v) {
  gchar *s = g_strstrip(g_strdup(v)); /* viene con salto de línea al final */
  gsize n = strlen(s);
  if (n >= 2 && s[0] == '"' && s[n - 1] == '"') {
    gchar *r = g_strndup(s + 1, n - 2);
    g_free(s);
    return r;
  }
  return s;
}

static gchar *expandir(const gchar *ruta) {
  if (ruta[0] == '~') return g_build_filename(g_get_home_dir(), ruta + 1, NULL);
  return g_strdup(ruta);
}

static void medir(Inst *in) {
  gchar *out = NULL;
  gchar *argv[] = {in->script, NULL};
  if (!g_spawn_sync(NULL, argv, NULL, G_SPAWN_STDERR_TO_DEV_NULL, NULL, NULL, &out, NULL, NULL,
                    NULL) || !out) {
    g_free(out);
    return;
  }
  /* línea 1: icono; línea 2: la lista */
  gchar **lineas = g_strsplit(out, "\n", 3);
  if (lineas[0] && lineas[0][0] && g_strcmp0(lineas[0], in->icono) &&
      g_file_test(lineas[0], G_FILE_TEST_EXISTS)) {
    GdkPixbuf *pb = gdk_pixbuf_new_from_file_at_size(lineas[0], in->tam, in->tam, NULL);
    if (pb) {
      gtk_image_set_from_pixbuf(GTK_IMAGE(in->img), pb);
      g_object_unref(pb);
      g_free(in->icono);
      in->icono = g_strdup(lineas[0]);
    }
  }
  if (in->label && lineas[0] && lineas[1]) gtk_label_set_markup(GTK_LABEL(in->label), lineas[1]);
  g_strfreev(lineas);
  g_free(out);
}

static gboolean tick(gpointer data) {
  Inst *in = data;
  if (!in->dentro) {
    in->timer = 0;
    return G_SOURCE_REMOVE;
  }
  medir(in);
  return G_SOURCE_CONTINUE;
}

static gboolean primer_tick(gpointer data) {
  Inst *in = data;
  if (!in->dentro) {
    in->timer = 0;
    return G_SOURCE_REMOVE;
  }
  medir(in);
  in->timer = g_timeout_add(2000, tick, in);
  return G_SOURCE_REMOVE;
}

static gboolean refrescar(gpointer data) {
  medir(data);
  return G_SOURCE_CONTINUE;
}

static gboolean refrescar_una_vez(gpointer data) {
  medir(data);
  return G_SOURCE_REMOVE;
}

static void ejecutar(Inst *in, int i) {
  if (!in->cmd[i]) return;
  gchar *argv[] = {"sh", "-c", in->cmd[i], NULL};
  g_spawn_async(NULL, argv, NULL, G_SPAWN_SEARCH_PATH, NULL, NULL, NULL, NULL);
  g_timeout_add(150, refrescar_una_vez, in); /* reflejar el cambio sin esperar al intervalo */
}

static gboolean click(GtkWidget *w, GdkEventButton *e, gpointer data) {
  if (e->type != GDK_BUTTON_PRESS) return FALSE;
  if (e->button == 1) ejecutar(data, 0);
  else if (e->button == 3) ejecutar(data, 1);
  return FALSE;
}

static gboolean scroll(GtkWidget *w, GdkEventScroll *e, gpointer data) {
  gdouble dx, dy;
  if (e->direction == GDK_SCROLL_UP) ejecutar(data, 2);
  else if (e->direction == GDK_SCROLL_DOWN) ejecutar(data, 3);
  else if (e->direction == GDK_SCROLL_SMOOTH && gdk_event_get_scroll_deltas((GdkEvent *)e, &dx, &dy)) {
    if (dy < 0) ejecutar(data, 2);
    else if (dy > 0) ejecutar(data, 3);
  }
  return FALSE;
}

static void colocar(Inst *in) {
  GtkWidget *top = gtk_widget_get_toplevel(in->evbox);
  GdkWindow *gw = gtk_widget_get_window(in->popup);
  if (!gw || !GTK_IS_WINDOW(top)) return;
  GtkAllocation a;
  gtk_widget_get_allocation(in->evbox, &a);
  gint x = 0, y = 0;
  gtk_widget_translate_coordinates(in->evbox, top, 0, 0, &x, &y);
  GdkRectangle rect = {x, y, a.width, a.height};
  gdk_window_move_to_rect(gw, &rect, GDK_GRAVITY_NORTH, GDK_GRAVITY_SOUTH,
                          GDK_ANCHOR_FLIP_Y | GDK_ANCHOR_SLIDE_X, 0, -2);
}

static void crear_popup(Inst *in) {
  GtkWidget *top = gtk_widget_get_toplevel(in->evbox);
  in->popup = gtk_window_new(GTK_WINDOW_POPUP);
  gtk_widget_set_name(in->popup, "barra-stats");
  gtk_window_set_type_hint(GTK_WINDOW(in->popup), GDK_WINDOW_TYPE_HINT_TOOLTIP);
  if (GTK_IS_WINDOW(top)) gtk_window_set_transient_for(GTK_WINDOW(in->popup), GTK_WINDOW(top));
  gtk_window_set_resizable(GTK_WINDOW(in->popup), FALSE);

  in->label = gtk_label_new(NULL);
  gtk_widget_set_name(in->label, "barra-stats-lista");
  gtk_container_add(GTK_CONTAINER(in->popup), in->label);
  gtk_widget_show(in->label);
  gtk_widget_realize(in->popup);
  /* La lista no recibe el mouse (como un tooltip): así el icono no pierde el cursor */
  cairo_region_t *vacia = cairo_region_create();
  gtk_widget_input_shape_combine_region(in->popup, vacia);
  cairo_region_destroy(vacia);
}

/*
 * Al aparecer la lista, Hyprland manda un "leave" a la barra aunque el cursor no se
 * haya movido, y después no vuelve a mandar "enter". Por eso:
 *   - se ignora ese primer leave si llega justo al mostrarse (< 300 ms);
 *   - la lista se esconde cuando el cursor se mueve por la barra fuera del icono,
 *     o cuando sale de la barra (cualquier leave posterior).
 */
#define VENTANA_FALSO_US (300 * 1000)

static void esconder(Inst *in) {
  if (!in->dentro) return;
  in->dentro = FALSE;
  if (in->timer) {
    g_source_remove(in->timer);
    in->timer = 0;
  }
  if (in->popup) gtk_widget_hide(in->popup);
}

static void mostrar(Inst *in) {
  if (in->dentro) return;
  in->dentro = TRUE;
  in->t_mostrar = g_get_monotonic_time();
  in->falso_usado = FALSE;
  if (!in->popup) crear_popup(in);
  medir(in); /* RAM, temperaturas y GPU salen al instante; CPU/red a los 0.5 s */
  colocar(in);
  gtk_widget_show(in->popup);
  colocar(in);
  if (in->timer) g_source_remove(in->timer);
  in->timer = g_timeout_add(500, primer_tick, in);
}

/* ¿Es el leave falso que llega al mostrarse la lista? */
static gboolean es_falso(Inst *in) {
  if (!in->falso_usado && g_get_monotonic_time() - in->t_mostrar < VENTANA_FALSO_US) {
    in->falso_usado = TRUE;
    return TRUE;
  }
  return FALSE;
}

static gboolean entrar(GtkWidget *w, GdkEventCrossing *e, gpointer data) {
  if (e->detail != GDK_NOTIFY_INFERIOR) mostrar(data);
  return FALSE;
}

static gboolean mover(GtkWidget *w, GdkEventMotion *e, gpointer data) {
  mostrar(data);
  return FALSE;
}

static gboolean salir(GtkWidget *w, GdkEventCrossing *e, gpointer data) {
  Inst *in = data;
  if (e->detail == GDK_NOTIFY_INFERIOR || !in->dentro) return FALSE;
  if (!es_falso(in)) esconder(in);
  return FALSE;
}

/* Posición actual del cursor respecto al icono */
static gboolean sobre_icono(Inst *in) {
  GdkWindow *win = gtk_widget_get_window(in->evbox);
  GdkSeat *seat = gdk_display_get_default_seat(gtk_widget_get_display(in->evbox));
  if (!win || !seat) return FALSE;
  gint x, y;
  gdk_window_get_device_position(win, gdk_seat_get_pointer(seat), &x, &y, NULL);
  GtkAllocation a;
  gtk_widget_get_allocation(in->evbox, &a);
  if (!gtk_widget_get_has_window(in->evbox)) {
    x -= a.x;
    y -= a.y;
  }
  return x >= 0 && y >= 0 && x < a.width && y < a.height;
}

/* Movimiento en cualquier parte de la barra: si no es sobre el icono, esconder.
 * (durante un movimiento sobre la barra la posición del cursor está al día) */
static gboolean mover_barra(GtkWidget *top, GdkEventMotion *e, gpointer data) {
  Inst *in = data;
  if (in->dentro && !sobre_icono(in)) esconder(in);
  return FALSE;
}

/* El cursor salió de la barra */
static gboolean salir_barra(GtkWidget *top, GdkEventCrossing *e, gpointer data) {
  Inst *in = data;
  if (e->detail == GDK_NOTIFY_INFERIOR || !in->dentro) return FALSE;
  if (g_get_monotonic_time() - in->t_mostrar >= VENTANA_FALSO_US) esconder(in);
  return FALSE;
}

/* La barra (toplevel) solo existe cuando el icono ya está dentro de ella */
static void conectar_barra(GtkWidget *w, GtkWidget *prev, gpointer data) {
  Inst *in = data;
  GtkWidget *top = gtk_widget_get_toplevel(w);
  if (!GTK_IS_WINDOW(top) || in->conectado) return;
  in->conectado = TRUE; /* cada instancia escucha la barra por su cuenta */
  gtk_widget_add_events(top, GDK_POINTER_MOTION_MASK | GDK_LEAVE_NOTIFY_MASK);
  g_signal_connect(top, "motion-notify-event", G_CALLBACK(mover_barra), data);
  g_signal_connect(top, "leave-notify-event", G_CALLBACK(salir_barra), data);
}

void *wbcffi_init(const wbcffi_init_info *info, const wbcffi_config_entry *cfg, size_t n) {
  Inst *in = g_new0(Inst, 1);
  gchar *icono = NULL;
  gint tam = 16, intervalo = 0, margen = 0;
  const char *claves[4] = {"on-click", "on-click-right", "on-scroll-up", "on-scroll-down"};
  for (size_t i = 0; i < n; i++) {
    gchar *v = valor(cfg[i].value);
    if (!strcmp(cfg[i].key, "icon")) icono = expandir(v);
    else if (!strcmp(cfg[i].key, "script")) in->script = expandir(v);
    else if (!strcmp(cfg[i].key, "size")) tam = atoi(v);
    else if (!strcmp(cfg[i].key, "interval")) intervalo = atoi(v);
    else if (!strcmp(cfg[i].key, "margin")) margen = atoi(v);
    for (int k = 0; k < 4; k++)
      if (!strcmp(cfg[i].key, claves[k])) in->cmd[k] = g_strdup(v);
    g_free(v);
  }

  GtkContainer *root = info->get_root_widget(info->obj);
  in->evbox = gtk_event_box_new();
  gtk_widget_set_name(in->evbox, "barra-stats-icono");
  gtk_widget_add_events(in->evbox, GDK_ENTER_NOTIFY_MASK | GDK_LEAVE_NOTIFY_MASK | GDK_POINTER_MOTION_MASK |
                                       GDK_BUTTON_PRESS_MASK | GDK_SCROLL_MASK | GDK_SMOOTH_SCROLL_MASK);
  g_signal_connect(in->evbox, "button-press-event", G_CALLBACK(click), in);
  g_signal_connect(in->evbox, "scroll-event", G_CALLBACK(scroll), in);
  g_signal_connect(in->evbox, "enter-notify-event", G_CALLBACK(entrar), in);
  g_signal_connect(in->evbox, "leave-notify-event", G_CALLBACK(salir), in);
  g_signal_connect(in->evbox, "motion-notify-event", G_CALLBACK(mover), in);
  g_signal_connect(in->evbox, "hierarchy-changed", G_CALLBACK(conectar_barra), in);

  in->tam = tam;
  GdkPixbuf *pb = icono ? gdk_pixbuf_new_from_file_at_size(icono, tam, tam, NULL) : NULL;
  in->img = pb ? gtk_image_new_from_pixbuf(pb) : gtk_image_new();
  if (pb) g_object_unref(pb);
  in->icono = icono;
  gtk_widget_set_margin_start(in->img, margen);
  gtk_widget_set_margin_end(in->img, margen);
  gtk_container_add(GTK_CONTAINER(in->evbox), in->img);
  gtk_container_add(root, in->evbox);
  gtk_widget_show_all(in->evbox);
  if (intervalo > 0 && in->script) {
    medir(in); /* icono inicial */
    in->timer_icono = g_timeout_add_seconds(intervalo, refrescar, in);
  }
  return in;
}

void wbcffi_deinit(void *p) {
  Inst *in = p;
  in->dentro = FALSE;
  if (in->timer) g_source_remove(in->timer);
  if (in->timer_icono) g_source_remove(in->timer_icono);
  g_source_remove_by_user_data(in); /* refrescos pendientes tras un click */
  if (in->popup) gtk_widget_destroy(in->popup);
  g_free(in->script);
  g_free(in->icono);
  for (int k = 0; k < 4; k++) g_free(in->cmd[k]);
  g_free(in);
}

void wbcffi_update(void *p) {}
void wbcffi_refresh(void *p, int signal) {}
void wbcffi_doaction(void *p, const char *action) {}
