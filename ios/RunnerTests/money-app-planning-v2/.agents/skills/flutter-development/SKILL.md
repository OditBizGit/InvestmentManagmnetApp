---
name: flutter-development
description: Implement or review Flutter screens, Cubits, Drift adapters, navigation and networking.
---

# Flutter Development

Read Flutter requirements and relevant task only. Follow feature/screen folders; use constructor DI and one AppCubit for genuinely shared state, screen Cubits bridge shared data and cancel subscriptions on close. No Equatable or copyWith; immutable explicit states; separate persistent build state from one-shot listener effects using explicit effect identity and buildWhen/listenWhen. No screen-wide setState; widget-local exceptions require justification. Test effects do not repeat on rebuild, overlapping loaders dismiss only their own dialog, cancellation and disposal. Use Dio interceptors for redacted debug logs, single-flight refresh, typed network/HTTP failures, CancelToken per request. Preserve teal/light, black/dark, system default, responsive navigation, AutoRoute transitions and routed draggable desktop dialogs. Use Lottie SquareLoader and Smart Dialog toast; verify asset license and package support. Secure storage native, non-sensitive preferences only; never print secrets in toString. Test compact/wide layout, accessibility, themes, network failure and relevant platform builds.

Follow root AGENTS.md and the current approved task. Stop at the owner approval gate.
