#include "my_application.h"

#include <flutter_linux/flutter_linux.h>

#include <epoxy/egl.h>
#include <string.h>

#include "flutter/generated_plugin_registrant.h"

// Method channel name for file handling (must match Dart side)
static const char kFileHandlerChannel[] = "nodemse.app.everary/file_handler";

// Le runner repose sur FlApplication (Flutter >= 3.38) : le moteur demande la
// fenêtre de chaque vue via `create_window`, avant tout rendu.
struct _MyApplication {
  FlApplication parent_instance;
};

G_DEFINE_TYPE(MyApplication, my_application, fl_application_get_type())

// Moteur Flutter de la vue principale (renseigné dans create_window) : FlApplication
// n'expose pas d'accesseur `fl_application_get_engine` dans toutes les versions.
static FlEngine* g_main_engine = nullptr;

// Contournement du bug Flutter « GLX BadAccess / Failed to setup compositor
// shaders » avec les fenêtres secondaires sous X11 (flutter/flutter#186577) :
// le moteur laisse un contexte EGL courant sur le thread GTK, et libglvnd
// refuse alors le make-current GLX de GDK. On libère EGL avant chaque dessin
// de fenêtre et le contexte GDK à la réalisation des widgets d'une FlView.
static void clear_egl_context_before_paint(GdkFrameClock* clock,
                                           gpointer user_data) {
  if (eglGetCurrentContext() != EGL_NO_CONTEXT) {
    eglMakeCurrent(eglGetCurrentDisplay(), EGL_NO_SURFACE, EGL_NO_SURFACE,
                   EGL_NO_CONTEXT);
  }
}

static gboolean clear_gl_contexts_on_realize(GSignalInvocationHint* hint,
                                             guint n_params,
                                             const GValue* params,
                                             gpointer user_data) {
  GtkWidget* widget = GTK_WIDGET(g_value_get_object(&params[0]));
  if (GTK_IS_WINDOW(widget)) {
    g_signal_connect(gtk_widget_get_frame_clock(widget), "before-paint",
                     G_CALLBACK(clear_egl_context_before_paint), nullptr);
  }
  if (gtk_widget_get_ancestor(widget, fl_view_get_type()) != nullptr) {
    gdk_gl_context_clear_current();
  }
  return TRUE;
}

// Implements FlApplication::create_window.
//
// webview_plus (mode intégré) : les Webviews sont de vrais widgets GTK ajoutés
// par le plugin comme enfants overlay SOUS la vue Flutter. La FlView est
// dessinée par-dessus avec un fond TRANSPARENT ; le widget Webview de Dart
// perce un trou à son emplacement. Cette structure doit être créée ICI, avant
// que la FlView soit réalisée, sinon le plugin retombe en mode texture
// (lent et instable).
static GtkWindow* my_application_create_window(FlApplication* application,
                                               FlView* view) {
  GtkWindow* window =
      GTK_WINDOW(gtk_application_window_new(GTK_APPLICATION(application)));

  if (g_main_engine == nullptr) {
    g_main_engine = fl_view_get_engine(view);
    if (g_main_engine != nullptr) {
      g_object_add_weak_pointer(G_OBJECT(g_main_engine),
                                reinterpret_cast<gpointer*>(&g_main_engine));
    }
  }

  // Titre, icône, taille par défaut (comme Windows)
  gtk_window_set_title(window, "Everary");
  gtk_window_set_icon_name(window, "everary");
  gtk_window_set_default_size(window, 1280, 720);
  gtk_window_set_position(window, GTK_WIN_POS_CENTER);

  // Taille minimale de la fenêtre (comme Windows: 400x420)
  GdkGeometry geometry;
  geometry.min_width = 400;
  geometry.min_height = 420;
  gtk_window_set_geometry_hints(window, NULL, &geometry, GDK_HINT_MIN_SIZE);

  // Structure requise : overlay > (backdrop en dessous, FlView au-dessus).
  GtkWidget* overlay = gtk_overlay_new();
  GtkWidget* backdrop = gtk_fixed_new();
  gtk_container_add(GTK_CONTAINER(overlay), backdrop);
  gtk_widget_show(backdrop);

  GdkRGBA background_color = {0.0, 0.0, 0.0, 0.0};  // transparent
  fl_view_set_background_color(view, &background_color);
  gtk_overlay_add_overlay(GTK_OVERLAY(overlay), GTK_WIDGET(view));
  gtk_widget_show(overlay);
  gtk_container_add(GTK_CONTAINER(window), overlay);

  // Fond noir derrière la vue (évite un flash blanc/gris quand une Webview
  // est masquée brièvement). Installé une seule fois.
  static gboolean css_installed = FALSE;
  if (!css_installed) {
    css_installed = TRUE;
    GtkCssProvider* css = gtk_css_provider_new();
    gtk_css_provider_load_from_data(
        css, "window { background-color: #000000; }", -1, nullptr);
    gtk_style_context_add_provider_for_screen(
        gdk_screen_get_default(), GTK_STYLE_PROVIDER(css),
        GTK_STYLE_PROVIDER_PRIORITY_APPLICATION);
    g_object_unref(css);
  }

  return window;
}

// Implements FlApplication::register_plugins.
static void my_application_register_plugins(FlApplication* application,
                                            FlPluginRegistry* registry) {
  fl_register_plugins(registry);
}

static void my_application_class_init(MyApplicationClass* klass) {
  FL_APPLICATION_CLASS(klass)->create_window = my_application_create_window;
  FL_APPLICATION_CLASS(klass)->register_plugins =
      my_application_register_plugins;
}

static void my_application_init(MyApplication* self) {}

// GApplication "open" signal: receive files from new instances (single instance mode)
static void my_application_open(GApplication* application, GFile** files,
                                gint n_files, const gchar* hint) {
  // Activate the application first (brings window to front)
  g_application_activate(application);

  if (n_files < 1) return;

  // Get the Flutter engine from the application
  FlEngine* engine = g_main_engine;
  if (engine == nullptr) return;

  FlBinaryMessenger* messenger = fl_engine_get_binary_messenger(engine);
  if (messenger == nullptr) return;

  // Create method channel
  g_autoptr(FlStandardMethodCodec) codec = fl_standard_method_codec_new();
  g_autoptr(FlMethodChannel) channel =
      fl_method_channel_new(messenger, kFileHandlerChannel,
                            FL_METHOD_CODEC(codec));

  // Send each file to Flutter
  for (gint i = 0; i < n_files; i++) {
    gchar* path = g_file_get_path(files[i]);
    if (path != nullptr) {
      g_autoptr(FlValue) args = fl_value_new_string(path);
      fl_method_channel_invoke_method(channel, "openFile", args, nullptr,
                                      nullptr, nullptr);
      g_free(path);
    }
  }
}

MyApplication* my_application_new() {
  g_set_prgname(APPLICATION_ID);

  // Doit être installé avant la création de la première FlView.
  g_type_class_ref(GTK_TYPE_WIDGET);  // le signal « realize » doit exister
  g_signal_add_emission_hook(g_signal_lookup("realize", GTK_TYPE_WIDGET), 0,
                             clear_gl_contexts_on_realize, nullptr, nullptr);

  // G_APPLICATION_HANDLES_OPEN : instance unique + réception des fichiers ouverts.
  // Les fichiers passés en argument à une seconde instance sont envoyés à la première
  // via le signal "open".
  MyApplication* app = MY_APPLICATION(g_object_new(
      my_application_get_type(), "application-id", APPLICATION_ID, "flags",
      G_APPLICATION_HANDLES_OPEN, nullptr));

  // Connect the "open" signal to handle files from new instances
  g_signal_connect(app, "open", G_CALLBACK(my_application_open), nullptr);

  return app;
}
