// Shims propios de Yo-kai Watch 1 para los imports que el kit no resuelve solo.
//
// Se enlazan en arc_host con -DARC_PORT_SOURCES=<esta ruta> y se registran con
// arc::ShimSetPortResolver al cargar el módulo. Cubren los pendientes del
// inventario con ventana (ver README):
//   - EGL (13): SDL ya tiene el contexto GL; EGL solo lo confirma o lo pasa.
//   - libandroid (ventana, configuración, looper, input, sensores): valores
//     neutros. Sin eventos de input ni sensores, el juego no los lee.
//   - OpenSL ES (5): slCreateEngine responde "no soportado"; el juego sigue sin
//     audio. El audio real es un hito aparte.
//   - libc: alias de __strncpy_chk2 a strncpy.
//
// Decisiones que conviene revisar cuando el input y el audio se implementen:
//   - AMotionEvent_getX/Y/getAxisValue devuelven float. Aquí se exponen como
//     funciones de enteros; son inalcanzables mientras AInputQueue_getEvent
//     devuelva -1 (sin eventos), pero no deben usarse tal cual.
#include <SDL.h>

#include <cstddef>
#include <cstdint>
#include <cstring>

#include "shim.h"

namespace {

// --- EGL -------------------------------------------------------------------
// Los valores son identificadores opacos. SDL lleva el contexto real.
void* EglGetDisplay(void*) { return reinterpret_cast<void*>(1); }

int EglInitialize(void*, int* major, int* minor) {
  if (major) *major = 1;
  if (minor) *minor = 4;
  return 1;
}

int EglChooseConfig(void*, const int*, void** configs, int, int* num) {
  if (configs) configs[0] = reinterpret_cast<void*>(1);
  if (num) *num = 1;
  return 1;
}

void* EglCreateContext(void*, void*, void*, const int*) {
  return reinterpret_cast<void*>(2);
}

void* EglCreateWindowSurface(void*, void*, void*, const int*) {
  return reinterpret_cast<void*>(3);
}

int EglSurfaceAttrib(void*, void*, int, int) { return 1; }
int EglBindApi(unsigned int) { return 1; }
int EglSwapInterval(void*, int) { return 1; }
int EglMakeCurrent(void*, void*, void*, void*) { return 1; }
int EglDestroySurface(void*, void*) { return 1; }
int EglDestroyContext(void*, void*) { return 1; }
int EglTerminate(void*) { return 1; }

int EglSwapBuffers(void*, void*) {
  SDL_Window* win = SDL_GL_GetCurrentWindow();
  if (win) SDL_GL_SwapWindow(win);
  return 1;
}

// --- libandroid ------------------------------------------------------------
void NoOp() {}
void* NullPtr() { return nullptr; }
int Zero() { return 0; }

void* AConfigurationNew() { return reinterpret_cast<void*>(6); }
void* ALooperPrepare(int) { return reinterpret_cast<void*>(7); }
void* AAssetManagerFromJava(void*) { return reinterpret_cast<void*>(8); }

// Sin eventos: el juego ve una cola vacía.
int AInputQueueHasEvents(void*) { return 0; }
int AInputQueueGetEvent(void*, void**) { return -1; }

// Tamaño y formato de la ventana: lo que reporta SDL.
int ANativeWindowGetWidth(void*) {
  SDL_Window* win = SDL_GL_GetCurrentWindow();
  int w = 0, h = 0;
  if (win) SDL_GetWindowSize(win, &w, &h);
  return w;
}

int ANativeWindowGetHeight(void*) {
  SDL_Window* win = SDL_GL_GetCurrentWindow();
  int w = 0, h = 0;
  if (win) SDL_GetWindowSize(win, &w, &h);
  return h;
}

int ANativeWindowGetFormat(void*) {
  return 1;  // WINDOW_FORMAT_RGBA_8888
}

int ANativeWindowSetBuffersGeometry(void*, int, int, int) { return 0; }

// --- sensores (ASensor) ----------------------------------------------------
// Sin sensor por defecto, el juego omite la lectura de acelerómetro.
void* ASensorManagerGetInstance() { return reinterpret_cast<void*>(4); }
void* ASensorManagerCreateEventQueue(void*, void*, int, void*, void*) {
  return reinterpret_cast<void*>(5);
}

// --- OpenSL ES -------------------------------------------------------------
// SL_RESULT_FEATURE_UNSUPPORTED: el juego sigue sin audio.
int SlCreateEngine(void*, unsigned int, const void*, unsigned int, const void*,
                   const void*) {
  return 9;
}

// Identificadores de interfaz: datos de 16 bytes con dirección única.
unsigned char kSlIidBufferQueue[16], kSlIidEngine[16], kSlIidPlay[16],
    kSlIidVolume[16];

// --- libc ------------------------------------------------------------------
// Variante fortificada de strncpy de Bionic: (dst, src, n, tamaño_dst).
char* StrncpyChk2(char* dst, const char* src, size_t n, size_t) {
  return std::strncpy(dst, src, n);
}

struct Entry {
  const char* name;
  uint64_t address;
};

template <typename F>
uint64_t Addr(F f) {
  return reinterpret_cast<uint64_t>(f);
}

const Entry kEntries[] = {
    {"eglGetDisplay", Addr(&EglGetDisplay)},
    {"eglInitialize", Addr(&EglInitialize)},
    {"eglChooseConfig", Addr(&EglChooseConfig)},
    {"eglCreateContext", Addr(&EglCreateContext)},
    {"eglCreateWindowSurface", Addr(&EglCreateWindowSurface)},
    {"eglSurfaceAttrib", Addr(&EglSurfaceAttrib)},
    {"eglBindAPI", Addr(&EglBindApi)},
    {"eglSwapInterval", Addr(&EglSwapInterval)},
    {"eglMakeCurrent", Addr(&EglMakeCurrent)},
    {"eglDestroySurface", Addr(&EglDestroySurface)},
    {"eglDestroyContext", Addr(&EglDestroyContext)},
    {"eglTerminate", Addr(&EglTerminate)},
    {"eglSwapBuffers", Addr(&EglSwapBuffers)},

    {"ANativeActivity_setWindowFlags", Addr(&NoOp)},
    {"AConfiguration_new", Addr(&AConfigurationNew)},
    {"AConfiguration_delete", Addr(&NoOp)},
    {"AConfiguration_fromAssetManager", Addr(&NoOp)},
    {"ALooper_prepare", Addr(&ALooperPrepare)},
    {"AInputQueue_hasEvents", Addr(&AInputQueueHasEvents)},
    {"AInputQueue_getEvent", Addr(&AInputQueueGetEvent)},
    {"AInputQueue_finishEvent", Addr(&NoOp)},
    {"AInputEvent_getType", Addr(&Zero)},
    {"AKeyEvent_getAction", Addr(&Zero)},
    {"AKeyEvent_getKeyCode", Addr(&Zero)},
    {"AMotionEvent_getPointerId", Addr(&Zero)},
    {"AMotionEvent_getPointerCount", Addr(&Zero)},
    {"AMotionEvent_getX", Addr(&Zero)},
    {"AMotionEvent_getY", Addr(&Zero)},
    {"AMotionEvent_getAxisValue", Addr(&Zero)},
    {"ANativeWindow_getWidth", Addr(&ANativeWindowGetWidth)},
    {"ANativeWindow_getHeight", Addr(&ANativeWindowGetHeight)},
    {"ANativeWindow_getFormat", Addr(&ANativeWindowGetFormat)},
    {"ANativeWindow_setBuffersGeometry", Addr(&ANativeWindowSetBuffersGeometry)},
    {"AAssetManager_fromJava", Addr(&AAssetManagerFromJava)},

    {"ASensorManager_getInstance", Addr(&ASensorManagerGetInstance)},
    {"ASensorManager_getDefaultSensor", Addr(&NullPtr)},
    {"ASensorManager_createEventQueue", Addr(&ASensorManagerCreateEventQueue)},
    {"ASensorManager_destroyEventQueue", Addr(&NoOp)},
    {"ASensorEventQueue_enableSensor", Addr(&Zero)},
    {"ASensorEventQueue_disableSensor", Addr(&Zero)},
    {"ASensorEventQueue_setEventRate", Addr(&Zero)},
    {"ASensorEventQueue_getEvents", Addr(&Zero)},

    {"slCreateEngine", Addr(&SlCreateEngine)},
    {"__strncpy_chk2", Addr(&StrncpyChk2)},
};

uint64_t PortResolve(const char* name) {
  // Datos: las direcciones de los IID de OpenSL no son funciones.
  if (!std::strcmp(name, "SL_IID_BUFFERQUEUE"))
    return reinterpret_cast<uint64_t>(kSlIidBufferQueue);
  if (!std::strcmp(name, "SL_IID_ENGINE"))
    return reinterpret_cast<uint64_t>(kSlIidEngine);
  if (!std::strcmp(name, "SL_IID_PLAY"))
    return reinterpret_cast<uint64_t>(kSlIidPlay);
  if (!std::strcmp(name, "SL_IID_VOLUME"))
    return reinterpret_cast<uint64_t>(kSlIidVolume);
  for (const Entry& e : kEntries)
    if (!std::strcmp(e.name, name)) return e.address;
  return 0;
}

struct Register {
  Register() {
    arc::ShimSetPortResolver(&PortResolve);
  }
} g_register;

}  // namespace
