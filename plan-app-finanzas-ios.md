# Plan de Desarrollo — App iOS de Finanzas Personales 360°

> Documento maestro para entregar a **Claude Code**. Incluye visión, arquitectura, stack, fases incrementales, criterios de aceptación y mejoras sugeridas.

---

## 1. Visión del Producto

Una app **iOS nativa** que permita al usuario administrar **el 100% de sus finanzas personales** (gastos, ingresos, gastos fijos, presupuestos, metas, deudas, inversiones básicas) con una experiencia **moderna, minimalista, intuitiva y visualmente excelente**.

**Modelo Freemium:**
- **Free:** todo local en el dispositivo (SwiftData). Privacidad total, sin cuenta requerida.
- **Premium (suscripción):** sincronización en la nube, multi-dispositivo, multi-plataforma futura, exportación avanzada, categorización con IA, respaldos automáticos.

**Principios de diseño:**
1. *Privacy-first*: el usuario decide cuándo (y si) sus datos salen del dispositivo.
2. *Offline-first*: todo funciona sin internet.
3. *Glanceable*: la información clave se entiende en menos de 3 segundos.
4. *Frictionless input*: agregar un gasto debe tomar menos de 5 segundos.

---

## 2. Stack Tecnológico Recomendado

| Capa | Tecnología | Razón |
|---|---|---|
| Lenguaje | **Swift 6** | Estándar nativo, concurrencia estricta |
| UI | **SwiftUI** (iOS 17+) | Declarativo, moderno, animaciones fluidas |
| Persistencia local | **SwiftData** | API moderna, integración nativa con SwiftUI |
| Sync nube (Premium) | **CloudKit** (fase 1) → **Supabase/Firebase** (fase 2 multi-plataforma) | CloudKit es gratis, privado y nativo; Supabase prepara el terreno cross-platform |
| Gráficas | **Swift Charts** | Framework oficial, nativo, bellísimo |
| Pagos / suscripciones | **StoreKit 2** + **RevenueCat** (opcional) | Estándar Apple, RevenueCat simplifica analytics y entitlements |
| Autenticación (Premium) | **Sign in with Apple** | Requerido por App Store, fricción mínima |
| Notificaciones | **UserNotifications** | Recordatorios de gastos fijos, metas |
| Widgets | **WidgetKit** | Resumen rápido en home screen y lock screen |
| Atajos / Siri | **App Intents** | "Hey Siri, agrega gasto de 200 pesos en comida" |
| Seguridad | **LocalAuthentication** (Face ID / Touch ID) + **Keychain** | Bloqueo de app, tokens seguros |
| OCR de tickets (Premium) | **Vision framework** + Claude Haiku | Captura automática de gastos |
| Analytics | **TelemetryDeck** o **PostHog** | Privacy-friendly |
| Crash reporting | **Sentry** | Estándar de la industria |

---

## 3. Arquitectura

**Patrón:** MVVM + Repositorios + Casos de uso (clean-ish, sin sobre-ingeniería).

```
App/
├── Core/
│   ├── Models/          (SwiftData @Model: Transaction, Category, Account, Budget, Goal...)
│   ├── Repositories/    (Protocol + LocalRepo + CloudRepo)
│   ├── Services/        (CurrencyService, NotificationService, BiometricService...)
│   └── Extensions/
├── Features/
│   ├── Onboarding/
│   ├── Dashboard/
│   ├── Transactions/
│   ├── Budgets/
│   ├── Goals/
│   ├── Reports/
│   ├── Accounts/
│   ├── Settings/
│   └── Paywall/
├── DesignSystem/        (Colors, Typography, Spacing, Components reutilizables)
├── Resources/
└── App.swift
```

**Regla de oro:** Las vistas SwiftUI nunca tocan SwiftData directamente; siempre pasan por un ViewModel que usa un Repository (protocolo). Esto permite intercambiar Local ↔ Cloud sin reescribir UI.

---

## 4. Modelo de Datos (mínimo viable)

- **Account** — cuentas: efectivo, débito, crédito, ahorros, inversión.
- **Transaction** — ingresos y gastos. Campos: id, monto, fecha, categoría, cuenta, tipo (income/expense/transfer), notas, adjunto, tags, recurrencia.
- **Category** — sistema (predefinidas) y personalizadas, con icono SF Symbol y color.
- **RecurringTransaction** — gastos/ingresos fijos (renta, suscripciones, sueldo).
- **Budget** — presupuesto por categoría/mes.
- **Goal** — metas de ahorro (monto objetivo, fecha límite, progreso).
- **Debt** — préstamos, tarjetas con tasa de interés.
- **CurrencyRate** — caché de tasas de cambio.

---

## 5. Diseño y UX

**Inspiración:** Copilot Money, Monarch Money, MoneyCoach, Linear (por su minimalismo).

**Sistema de diseño:**
- **Tipografía:** SF Pro (sistema). Jerarquía: Display → Title → Headline → Body → Caption.
- **Color:** Modo claro y oscuro nativos. Paleta: 1 acento (configurable), grises neutros, verdes/rojos semánticos para income/expense.
- **Espaciado:** múltiplos de 4pt. Padding generoso.
- **Componentes:** cards con esquinas 16pt, sombras sutiles, blur backgrounds (Material).
- **Microinteracciones:** haptics en cada acción importante, animaciones spring, transiciones matchedGeometryEffect.
- **Accesibilidad:** Dynamic Type, VoiceOver, contraste AAA donde sea posible.

---

## 6. FASES DE DESARROLLO

> Cada fase es un *milestone* entregable. Claude Code debe completar y validar una fase antes de pasar a la siguiente.

### FASE 0 — Setup del Proyecto (½ día)
**Objetivo:** Tener el esqueleto listo para construir.
- [ ] Crear proyecto Xcode (iOS 17+, SwiftUI, Swift 6).
- [ ] Configurar bundle ID, equipo, capabilities (CloudKit, Sign in with Apple, In-App Purchase, Push Notifications).
- [ ] Estructura de carpetas según arquitectura definida.
- [ ] Git + .gitignore + README.
- [ ] SwiftLint + SwiftFormat configurados.
- [ ] Crear esquemas Debug/Release.
- [ ] Configurar Sentry y TelemetryDeck (placeholders).

**Entregable:** App vacía que compila y corre en simulador.

---

### FASE 1 — Sistema de Diseño y Componentes Base (2-3 días)
**Objetivo:** Tener la "paleta de Lego" para construir cualquier pantalla rápido.
- [ ] `DesignSystem/Colors.swift` con paleta semántica y soporte dark mode.
- [ ] `DesignSystem/Typography.swift` con estilos reutilizables.
- [ ] `DesignSystem/Spacing.swift`.
- [ ] Componentes: `PrimaryButton`, `SecondaryButton`, `Card`, `ListRow`, `EmptyState`, `LoadingView`, `SectionHeader`, `AmountText` (con formato moneda automático), `CategoryIcon`.
- [ ] Helpers: `HapticManager`, `CurrencyFormatter` (configurable MXN/USD/etc).
- [ ] Vista de "Component Gallery" interna (solo en debug) para previsualizar todo.

**Entregable:** Galería navegable con todos los componentes.

---

### FASE 2 — Modelo de Datos Local (SwiftData) (2 días)
**Objetivo:** Persistencia local funcionando.
- [ ] Definir todos los `@Model` (Account, Transaction, Category, Budget, Goal, RecurringTransaction, Debt).
- [ ] Crear `ModelContainer` y configuración.
- [ ] Seeder de categorías y cuenta default al primer launch.
- [ ] Repositorios protocolo + implementación local: `TransactionRepository`, `AccountRepository`, etc.
- [ ] Tests unitarios básicos del repositorio.

**Entregable:** Capacidad de crear/leer/actualizar/borrar transacciones desde código (sin UI todavía).

---

### FASE 3 — Onboarding y Configuración Inicial (1-2 días)
**Objetivo:** Primera experiencia del usuario.
- [ ] Pantallas de onboarding (3-4 slides explicando propuesta de valor).
- [ ] Selector de moneda principal.
- [ ] Creación de primera cuenta (efectivo + opcionales).
- [ ] Permiso de notificaciones (pedir contextualmente, no aquí).
- [ ] Flag `hasCompletedOnboarding` en `@AppStorage`.

**Entregable:** Flujo completo desde primer launch hasta dashboard vacío.

---

### FASE 4 — Captura de Transacciones (3-4 días) 🔑 *Feature crítica*
**Objetivo:** Que agregar un gasto sea **rapidísimo**.
- [ ] Sheet modal de "Nueva transacción" accesible desde botón flotante en cualquier pantalla.
- [ ] Teclado numérico custom grande (estilo calculadora).
- [ ] Selector horizontal de categorías con iconos.
- [ ] Selector de cuenta.
- [ ] Toggle Income/Expense/Transfer.
- [ ] Fecha (default hoy), notas opcionales, tags.
- [ ] Adjuntar foto de ticket (opcional).
- [ ] Soporte para transacciones recurrentes (toggle "se repite" → frecuencia).
- [ ] Edición y borrado de transacción.
- [ ] Lista de transacciones con búsqueda, filtros (fecha, categoría, cuenta, tipo) y agrupación por día.
- [ ] Swipe actions (editar, borrar, duplicar).

**Entregable:** Usuario puede registrar y consultar todos sus movimientos.

---

### FASE 5 — Dashboard Principal (3 días)
**Objetivo:** Vista de inicio que cuenta la historia financiera del usuario en 3 segundos.
- [ ] Header con saldo total (suma de cuentas) y delta vs mes anterior.
- [ ] Card "Este mes": gastado vs presupuesto, ingresos, balance.
- [ ] Gráfica de gastos diarios del mes (Swift Charts, bar o line).
- [ ] Top 5 categorías de gasto del mes (donut chart).
- [ ] Próximos gastos fijos (próximos 7 días).
- [ ] Acceso rápido a "agregar transacción".
- [ ] Pull to refresh.

**Entregable:** Dashboard funcional alimentado con datos reales.

---

### FASE 6 — Gastos Fijos / Recurrentes (2 días)
**Objetivo:** Automatizar lo predecible.
- [ ] Pantalla dedicada a recurrentes (renta, suscripciones, sueldo, etc.).
- [ ] Crear, editar, pausar, eliminar.
- [ ] Motor que genera transacciones automáticamente en la fecha indicada (background task o al abrir app).
- [ ] Notificación local 1 día antes ("Mañana se cobra Netflix $219").
- [ ] Vista resumen: total de gastos fijos mensuales.

**Entregable:** Las suscripciones y recurrentes se generan solas.

---

### FASE 7 — Presupuestos (Budgets) (2 días)
**Objetivo:** Control proactivo del gasto.
- [ ] Crear presupuesto por categoría con período (semanal/mensual).
- [ ] Visualización con barra de progreso y % consumido.
- [ ] Alertas configurables (al 75%, 90%, 100%).
- [ ] Vista global "Estado de presupuestos del mes".

**Entregable:** Usuario puede asignar y monitorear presupuestos.

---

### FASE 8 — Metas de Ahorro (Goals) (1-2 días)
**Objetivo:** Motivar al ahorro con visualización.
- [ ] Crear meta (nombre, monto objetivo, fecha límite, icono, color, cuenta vinculada opcional).
- [ ] Vista de progreso visual (bonita, gamificada sin ser infantil).
- [ ] Aportes manuales o automáticos.
- [ ] Cálculo de "necesitas ahorrar X al mes para llegar a tiempo".

**Entregable:** Sistema de metas funcional.

---

### FASE 9 — Reportes y Analytics (3-4 días)
**Objetivo:** Insights profundos sobre comportamiento financiero.
- [ ] Pestaña "Reportes" con selector de período (semana/mes/año/custom).
- [ ] Gráficas con Swift Charts:
  - Income vs Expense por mes (barras agrupadas)
  - Tendencia de balance (línea)
  - Distribución por categoría (donut/treemap)
  - Heatmap de gastos por día
  - Comparativo mes a mes
- [ ] Métricas clave: tasa de ahorro, gasto promedio diario, categoría top, día que más gastas.
- [ ] Exportar a CSV/PDF.
- [ ] Insights automáticos ("Gastaste 30% más en restaurantes que el mes pasado").

**Entregable:** Sección de analytics completa.

---

### FASE 10 — Cuentas Múltiples y Transferencias (2 días)
**Objetivo:** Soportar la vida financiera real.
- [ ] CRUD de cuentas (efectivo, débito, crédito, ahorro, inversión).
- [ ] Tarjetas de crédito: límite, fecha de corte, fecha de pago, deuda actual.
- [ ] Transferencias entre cuentas (no afectan ingresos/gastos).
- [ ] Vista detalle de cuenta con su historial.

**Entregable:** Manejo profesional de múltiples cuentas.

---

### FASE 11 — Deudas y Préstamos (2 días)
**Objetivo:** Visibilidad y plan para salir de deudas.
- [ ] CRUD de deudas (monto, tasa, pago mínimo, fecha).
- [ ] Calculadora: cuánto pagar para liquidar en X meses.
- [ ] Estrategias: bola de nieve vs avalancha.
- [ ] Progreso visual.

**Entregable:** Módulo de deudas operativo.

---

### FASE 12 — Seguridad y Privacidad (1 día)
**Objetivo:** Proteger datos sensibles.
- [ ] Bloqueo con Face ID / Touch ID al abrir la app.
- [ ] Opción de auto-bloqueo después de X minutos en background.
- [ ] Modo "ocultar montos" (toggle rápido para mostrar la app sin revelar cifras).
- [ ] Exportar respaldo cifrado local.

**Entregable:** App segura.

---

### FASE 13 — Widgets, Siri y App Intents (2 días)
**Objetivo:** Reducir fricción al máximo.
- [ ] Widget pequeño: balance del mes.
- [ ] Widget mediano: gastos del día + categoría top.
- [ ] Widget grande: dashboard mini con gráfica.
- [ ] Widget de Lock Screen.
- [ ] App Intent "Agregar gasto" invocable desde Siri y Spotlight.
- [ ] Atajo de Control Center.

**Entregable:** Integración profunda con iOS.

---

### FASE 14 — Monetización: Paywall y Suscripción (3 días)
**Objetivo:** Empezar a generar ingresos.
- [ ] Definir entitlements Premium en App Store Connect.
- [ ] Integrar StoreKit 2 (o RevenueCat).
- [ ] Pantalla de paywall hermosa (mensual / anual / lifetime con descuento).
- [ ] Free trial de 7 días.
- [ ] Gating de features Premium: sync en nube, OCR de tickets, reportes avanzados, exportación PDF, widgets adicionales, categorización con IA, número ilimitado de cuentas/categorías custom.
- [ ] Restore purchases.
- [ ] Manejar estado Premium reactivamente en toda la app.

**Entregable:** Modelo de negocio activo.

---

### FASE 15 — Sincronización en la Nube con CloudKit (Premium) (4-5 días)
**Objetivo:** Multi-dispositivo seguro.
- [ ] Habilitar CloudKit en SwiftData (`ModelConfiguration` con `cloudKitDatabase`).
- [ ] Manejo de migración: usuario pasa de Free → Premium, sus datos locales suben a la nube.
- [ ] Resolución de conflictos.
- [ ] Indicador de estado de sync en UI.
- [ ] Manejar errores de cuota, sin internet, etc.
- [ ] Testing exhaustivo entre 2 dispositivos.

**Entregable:** Sincronización funcional para usuarios Premium.

---

### FASE 16 — Categorización Inteligente con IA (Premium) (2-3 días)
**Objetivo:** Diferenciador clave.
- [ ] Integración con Claude Haiku vía API.
- [ ] Al escribir descripción de un gasto, sugerir categoría automáticamente.
- [ ] OCR de tickets con Vision + Claude para extraer monto, fecha, comercio y categoría.
- [ ] Insights mensuales generados por IA ("Tu mes en resumen").

**Entregable:** Layer de IA opcional.

---

### FASE 17 — Pulido, Performance y Accesibilidad (2-3 días)
**Objetivo:** Calidad App Store.
- [ ] Audit de accesibilidad (VoiceOver, Dynamic Type, contraste).
- [ ] Profiling con Instruments (memoria, CPU, energía).
- [ ] Optimizar listas grandes con `LazyVStack`/`List` paginado.
- [ ] Animaciones revisadas y consistentes.
- [ ] Estados vacíos, errores y de carga en cada pantalla.
- [ ] Localización ES/EN (mínimo).
- [ ] Onboarding revisado.

**Entregable:** App pulida, lista para beta.

---

### FASE 18 — Beta (TestFlight) y Lanzamiento (1 semana)
- [ ] Subir build a TestFlight.
- [ ] Reclutar 20-50 beta testers.
- [ ] Iterar feedback en sprints cortos.
- [ ] Preparar assets de App Store: screenshots, video preview, descripción ASO, keywords.
- [ ] Política de privacidad y términos.
- [ ] Submit a review.
- [ ] Lanzamiento + plan de marketing inicial.

---

## 7. Mejoras Sugeridas (Roadmap Post-Lanzamiento)

1. **Open Banking / Belvo (México):** conexión automática con bancos mexicanos para importar transacciones.
2. **Multi-divisa con conversión automática:** ideal para viajeros y freelancers.
3. **Soporte para inversiones reales:** integración con APIs de cripto y mercados.
4. **Modo familiar / cuentas compartidas:** finanzas en pareja o familia.
5. **Apple Watch app:** registro express desde la muñeca.
6. **Gamificación inteligente:** rachas de ahorro, logros, sin ser infantil.
7. **Asistente financiero conversacional:** chat con IA sobre tus propias finanzas ("¿En qué gasté más este mes?").
8. **Exportación a contadores:** formato compatible con SAT (México).
9. **Mac app (Catalyst o nativa):** versión escritorio.
10. **Versión Android / Web (Premium):** justificación adicional para suscripción, requiere migrar backend a Supabase.

---

## 8. Estimación Total

| Bloque | Tiempo estimado |
|---|---|
| Fases 0-5 (MVP usable) | ~2 semanas |
| Fases 6-12 (App completa Free) | ~2 semanas |
| Fases 13-16 (Premium + IA) | ~2 semanas |
| Fases 17-18 (Pulido + Lanzamiento) | ~1.5 semanas |
| **Total a lanzamiento** | **~7-8 semanas** (1 desarrollador full-time con Claude Code) |

---

## 9. Instrucciones para Claude Code

1. Trabaja **una fase a la vez**. No avances hasta que la actual esté completa y probada.
2. Antes de cada fase, **lee este documento** y la sección correspondiente.
3. Después de cada fase, **escribe un breve resumen** de lo hecho, archivos creados/modificados y cómo probarlo.
4. Sigue **estrictamente** la arquitectura MVVM + Repositorios.
5. **Tests unitarios** mínimos para repositorios y servicios críticos.
6. Commits atómicos con mensajes convencionales (`feat:`, `fix:`, `refactor:`, etc.).
7. Si una decisión técnica no está clara, **propón 2-3 opciones** antes de implementar.
8. Prioriza **calidad sobre velocidad**. Esta app compite con productos pulidos.

---

**Versión del documento:** 1.0
**Próximo paso:** Iniciar Fase 0.
