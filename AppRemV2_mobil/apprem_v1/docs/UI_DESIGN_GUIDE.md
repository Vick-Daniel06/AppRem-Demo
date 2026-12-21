# Guía de Diseño, UX y Mapa de Pantallas — AppRem V2 (Flutter)

## 1. Reglas Estrictas de Arquitectura (Para el Modelo de IA)

Antes de escribir cualquier widget, el modelo debe respetar estas reglas sin excepción:

1. **Prohibido tocar `Domain/`, `Data/` y `Presentation/blocs/`:** Toda la lógica de negocio, SQLite (Drift), servicios nativos y los 7 BLoCs ya están implementados y probados. La IA solo crea o edita archivos dentro de:
   * `lib/Presentation/theme/`
   * `lib/Presentation/widgets/`
   * `lib/Presentation/pages/`
   * `lib/Presentation/routers/app_router.dart` (solo para reemplazar `_PlaceholderPage` por la pantalla real)
   * `lib/main.dart` (solo para conectar `AppTheme.lightTheme`)
2. **Respetar nombres reales de carpetas y archivos del proyecto:**
   * `Presentation/blocs/session/` → `SessionBloc`, `SessionEvent`, `SessionState`
   * `Presentation/blocs/clients/` → `ClientBloc`, `ClientEvent`, `ClientState` *(ojo: el evento de búsqueda es `SearchClientEvent` en singular)*
   * `Presentation/blocs/products/` → `ProductBloc`, `ProductsEvent`, `ProductState` *(el evento es `SearchProductsEvent`)*
   * `Presentation/blocs/deviceAction/` → `DeviceActionBloc`, `DeviceActionEvent`, `DeviceActionState`
   * `Presentation/blocs/remissionForm/` → `remForm_bloc.dart` (`RemformBloc`), `remForm_event.dart` (`RemformEvent`), `remForm_state.dart` (`RemformState`)
   * `Presentation/blocs/historial/` → `HistorialBloc`, `HistorialEvent`, `HistorialState` *(incluye `SearchHistoryEvent` y `searchQuery`)*
   * `Presentation/blocs/pdfGenerate/` → `PdfGenerateBloc`, `PdfGenerateEvent`, `PdfGenerateState`
3. **Cero lógica de negocio en widgets:** Nunca calcular folios, validar UUIDs ni escribir en SQLite desde la UI. Todo pasa por `context.read<XBloc>().add(...)`.
4. **Validación preventiva en UI + Retroalimentación clara (OBLIGATORIO):**
   * Toda pantalla o modal con entrada de datos debe validar en UI (`Form` + `GlobalKey<FormState>` + `validator` inline) **antes** de despachar eventos al BLoC, indicando con texto claro en rojo (`dangerRed`) qué campo falta o tiene un formato inválido (ej. precio negativo, cantidad en cero, campo vacío, peso faltante en productos por `Peso`).
   * Si falta un requisito visual que no es un `TextField` (ej. cliente sin seleccionar, lista de productos vacía, firma del cliente o del vendedor faltante), mostrar un mensaje claro mediante `SnackBar` en `dangerRed` o un aviso visible junto a la sección correspondiente. **Nunca fallar en silencio ni dejar un botón sin respuesta.**
   * Conectar siempre un `BlocListener` que escuche `errorMessage` y `successMessage` del BLoC para mostrar `SnackBar` con el mensaje exacto del Dominio (verde `successGreen` para éxito, rojo `dangerRed` para error).
5. **Manejo seguro de `SessionBloc` en `BlocListener`:** En `SessionState`, usar siempre `listenWhen: (prev, curr) => prev.errorMessage != curr.errorMessage || prev.successMessage != curr.successMessage` para evitar repetir `SnackBar`s.
6. **Manejo seguro de `PdfGenerateBloc`:** Antes de disparar `SharePdfEvent`, asegurar que ya existan los bytes con `GeneratePdfPreviewEvent` (esperando `state.hasPdfReady == true`) para aprovechar el caché en memoria sin regenerar el PDF.
7. **Ciclo de vida de archivos en `DeviceActionBloc`:**
   * Al guardar exitosamente una remisión (`RemissionFormStatus.submitted`) → disparar **`ResetDeviceActionStateEvent()`** (limpia estado sin borrar archivos del disco).
   * Al salir/cancelar el formulario sin guardar → disparar **`DiscardDraftMediaEvent()`** (borra fotos/firmas temporales huérfanas).
8. **Visor de imágenes híbrido:** Toda ruta de logo, firma o foto de evidencia puede ser una ruta local (`/data/...`) o una URL remota (`http://` / `https://`). Usar siempre un widget helper compartido (`AppImageViewer`) en lugar de llamar `Image.file` directo.

---

## 2. Sistema de Diseño (`lib/Presentation/theme/app_theme.dart`)

**Dirección visual:** Utilitario limpio de alto contraste (claridad estructural y jerarquía financiera inspirada en apps como Mercado Pago, pero con identidad propia basada en **Azul Marino + Azul Petróleo** sobre superficies claras, sin fondos oscuros ni sombras pesadas, pensado para usarse de pie y bajo el sol en la calle).

### Paleta de colores exacta

| Token (`AppColors`) | Hex | Uso en la interfaz |
| :--- | :--- | :--- |
| `navyPrimary` | `#1E3A5F` | Cabeceras principales (Home y tarjetas hero), folios, títulos clave. Coincide 100% con el PDF. |
| `petrolAccent` | `#0E7490` | **Color de acción principal:** botón "Nueva Remisión", FAB `+`, ícono activo de la barra inferior, botones primarios (`FilledButton`) y links. |
| `petrolLight` | `#E0F2FE` | Fondos suaves de chips (`Unidad`/`Peso`/`Metro`), íconos en contenedores y tarjetas de acceso rápido en `SearchPage`. |
| `petrolBorder` | `#BAE6FD` | Borde sutil de elementos destacados o seleccionados (ej. cliente seleccionado en formulario). |
| `scaffoldBg` | `#F4F6F8` | Fondo general de todas las pantallas para que las tarjetas blancas resalten sin sombras. |
| `surfaceWhite` | `#FFFFFF` | Tarjetas, barras de búsqueda, modales (`BottomSheet`) y barra de navegación inferior. |
| `borderNeutral` | `#D0D7DE` | Borde `1 px` de tarjetas, inputs y divisores. |
| `textPrimary` | `#111827` | Nombres, montos y textos principales (contraste máximo en exteriores). |
| `textSecondary` | `#57606A` | Fechas, ubicaciones, etiquetas y subtítulos. |
| `successGreen` | `#15803D` | Confirmaciones, check de firma capturada, estado "Suscripción activa", botón final "Guardar Remisión". |
| `successBg` | `#DCFCE7` | Fondo de badges de éxito (ej. "Firmado"). |
| `warningAmber` | `#D97706` | Alertas no bloqueantes ("Falta firma del vendedor", "Solo local / Sin respaldo"). |
| `warningBg` | `#FEF3C7` | Fondo de avisos ámbar. |
| `dangerRed` | `#DC2626` | Botón eliminar (*Soft Delete*), errores de validación y `SnackBar` de error. |

### Reglas de estilo y UX táctil
* **Material 3** (`useMaterial3: true`).
* **Tarjetas (`CardThemeData`):** Fondo `#FFFFFF`, elevación `0`, borde `1 px` `#D0D7DE`, radio `14 px`.
* **Botones primarios (`FilledButton`):** Alto mínimo `50 px`, radio `12 px`, texto `15 px` semi-negrita (fácil de presionar con el pulgar en movimiento).
* **Inputs (`InputDecorationTheme`):** Fondo `#FFFFFF`, borde redondeado `12 px`, borde activo `1.8 px` en `petrolAccent` (`#0E7490`), borde de error en `dangerRed` (`#DC2626`).
* **Cifras financieras:** Todo monto (`$1,250.00`), cantidad (`2.5 kg`) y folio (`#0014`) debe aplicar `fontFeatures: [FontFeature.tabularFigures()]` para alineación limpia y lectura inmediata.
* **Fechas:** Convertir siempre `creationDate.toLocal()` antes de mostrar en pantalla (SQLite almacena UTC).
* **Espaciado consistente:** Padding horizontal de pantalla `16 px`; separación entre secciones `16–20 px`; entre tarjetas de lista `10 px`.

---

## 3. Widgets Compartidos Reutilizables (`lib/Presentation/widgets/`)

Construir estos componentes **antes** que las pantallas evita duplicar código y garantiza consistencia visual y de validación en toda la app:

| Archivo | Propósito, validaciones y detalles clave |
| :--- | :--- |
| `app_image_viewer.dart` | Recibe `String? path`, `BoxFit`, `Widget placeholder`. Detecta automáticamente si empieza con `http://` o `https://` (`Image.network` con `errorBuilder`) o si es archivo local (`Image.file` validando `File(path).existsSync()`). Si el archivo no existe o falla, muestra el `placeholder` sin crashear. |
| `empty_state_view.dart` | Ícono en círculo `petrolLight`, título, subtítulo breve y botón opcional de acción (ej. *"Agregar mi primer cliente"*). |
| `remission_card.dart` | Tarjeta estándar de una remisión (usada en **Home**, **Search** y **Historial**): badge `#FOLIO` en `navyPrimary`, nombre del cliente (`clientNameSnapshot`), fecha local formateada, cantidad de productos (`X artículos`), monto total en negrita (`tabularFigures`) y pequeño indicador discreto de estado local/nube (`isSynced`). |
| `signature_pad_modal.dart` | Modal inferior o diálogo que ocupa **80–85% del alto de la pantalla** (bloqueando el scroll de fondo). Usa el paquete `signature` (`exportBackgroundColor: Colors.transparent`, `penColor: Color(0xFF111827)`, grosor `3.0`). Incluye título (*"Firma del Cliente"* o *"Firma del Vendedor"*), línea guía sutil abajo del lienzo, botón **"Limpiar"** y botón **"Aceptar firma"**. **Validación:** si `controller.isEmpty`, no cierra el modal y muestra un aviso claro (*"Traza tu firma antes de aceptar"*). |
| `client_form_sheet.dart` | `BottomSheet` reutilizable para **Crear o Editar** un cliente (usado en **Página 5** y desde el modal de **Página 3**). Campos: Nombre del cliente y Ubicación. **Validación:** `Form` con `validator` obligatorio en ambos campos (mínimo 2 caracteres, sin espacios vacíos). Lee `account.id` de `SessionBloc`, despacha `CreateClientEvent` o `UpdateClientEvent` a `ClientBloc` y se cierra en `BlocListener` devolviendo el `Client` creado (`lastCreatedClient`) o `true`. |
| `product_form_sheet.dart` | `BottomSheet` reutilizable para **Crear o Editar** un producto (usado en **Página 6** y desde el modal de **Página 3**). Campos: Nombre, selector segmentado de `SaleMethod` (`Unidad`, `Peso`, `Metro`), campo condicional `Peso referencial (kg)` visible/obligatorio solo cuando `saleMethod == SaleMethod.Peso`, Precio sugerido (`$`) y Descripción opcional. **Validación:** nombre obligatorio (mín. 2 caracteres), precio numérico válido `>= 0`, peso numérico `> 0` si `saleMethod == SaleMethod.Peso`. Despacha `CreateProductEvent` o `UpdateProductEvent` (`clearWeight: saleMethod != SaleMethod.Peso`). |
| `line_item_editor_sheet.dart` | `BottomSheet` para agregar o editar un renglón dentro de **Página 3** (`CreateRemissionPage`). Muestra el producto elegido y su precio sugerido original como referencia, permite editar **Cantidad** (teclado decimal si es `Peso`/`Metro`, numérico si es `Unidad`), **Precio unitario para esta nota** (prellenado con `suggestedPrice`), **Nota opcional** (máx. 250 caracteres con contador) y muestra el **Subtotal en vivo**. **Validación:** cantidad numérica `> 0`, precio numérico `>= 0`, nota `<= 250` caracteres; no permite confirmar con campos inválidos. |

---

## 4. Mapa Completo Pantalla por Pantalla (8 Pantallas)

### Pantalla 1 — `HomePage` (`lib/Presentation/pages/home_page.dart`)
* **Ruta:** `AppRoutes.home` (`/home`) · **Barra inferior:** Visible (Tab 0).
* **BLoCs:** `SessionBloc` (global) + `HistorialBloc` (provisto por ruta).
* **Estructura visual (de arriba hacia abajo):**
  1. **Encabezado tipo tarjeta financiera (`navyPrimary` con degradado muy sutil hacia `petrolAccent`):**
     * A la izquierda: avatar cuadrado redondeado (`52 px`) con el logo del negocio (`AppImageViewer`) o iniciales si no hay logo.
     * Al centro: nombre del negocio (`account.companyName`) en blanco negrita + subtítulo con nombre del vendedor (`user.userName` o *"Configura tu nombre"*) y pequeño chip de estado (*"Modo Local"* / *"Respaldo Activo"*).
     * A la derecha: botón discreto con ícono de lápiz (`Icons.edit_outlined`) que navega a `context.go(AppRoutes.profile)`.
  2. **Tarjeta flotante de acción principal:**
     * Botón ancho destacado en `petrolAccent` (`54 px` alto): **"+ Nueva Remisión"** → navega a `context.go(AppRoutes.createRemission)`.
     * Debajo (compacto): aviso ámbar **solo si falta la firma del vendedor** (`user.userSignatureUrl == null`), tocable para ir a `ProfilePage` a configurarla.
  3. **Sección "Últimas remisiones":**
     * Encabezado de fila: título *"Recientes"* a la izquierda + botón de texto *"Ver todas"* a la derecha → `context.go(AppRoutes.remissionsHistory)`.
     * Lista vertical con `RefreshIndicator` (`LoadHistoryEvent(isRefresh: true)`) mostrando **máximo 10 elementos** (`state.remissions.take(10).toList()`) usando `RemissionCard`.
     * Al tocar cualquier `RemissionCard`: `context.push(AppRoutes.pdfPreview, extra: PdfPreviewArgs(remission: item))`.
* **Validaciones y mensajes al usuario:**
  * Si no hay remisiones: `EmptyStateView` con mensaje *"Aún no has creado notas de remisión"* y botón directo a Crear.
  * Si falla la carga de historial (`HistorialState.errorMessage`): mostrar `SnackBar` rojo con el error y botón *"Reintentar"* (`LoadHistoryEvent()`).

---

### Pantalla 2 — `ProfilePage` (`lib/Presentation/pages/profile_page.dart`)
* **Ruta:** `AppRoutes.profile` (`/profile`) · **Barra inferior:** Visible (Tab 3).
* **BLoCs:** `SessionBloc` (global).
* **Estructura visual (3 tarjetas limpias dentro de `ListView`):**
  1. **Tarjeta "Mi Negocio" (`Account`):**
     * Vista previa del logotipo (`72x72`) con botones **"Cambiar logo"** (abre sheet eligiendo Cámara o Galería → `PickCompanyLogoEvent`) y **"Quitar"** (solo si existe logo → `RemoveCompanyLogoEvent`).
     * Campo de texto editable para **Nombre de la empresa** + botón guardar → `UpdateCompanyProfileEvent(companyName: ...)`.
  2. **Tarjeta "Datos del Vendedor" (`User`):**
     * Campo de texto editable para **Nombre del vendedor** + botón guardar → `UpdateSellerNameEvent(userName: ...)`.
     * Bloque **Firma del vendedor (reutilizable):**
       * Si existe `user.userSignatureUrl`: recuadro blanco con borde punteado mostrando la imagen de la firma (`AppImageViewer`) + botones *"Cambiar firma"* y *"Eliminar"*.
       * Si no existe: botón grande *"Crear mi firma"* que abre `SignaturePadModal` y al recibir `pngBytes` dispara `SaveSellerSignatureEvent(pngBytes)`.
  3. **Tarjeta "Respaldo en la Nube y Suscripción" (Preparada para Promote / RevenueCat):**
     * Muestra el estado actual con badge claro (`state.hasActiveSubscription` → verde *"Activa hasta DD/MM/AAAA"* o neutro *"Cuenta Local (Sin respaldo)"*).
     * Si hay `user.email`, lo muestra como correo vinculado (solo lectura).
     * Botón destacado en `petrolAccent`: **"Vincular cuenta y activar respaldo"** (muestra diálogo informativo limpio indicando que la sincronización en la nube se activará próximamente).
* **Validaciones y mensajes al usuario:**
  * **Nombre del negocio:** obligatorio (no vacío, mínimo 2 caracteres). Mostrar error inline si el usuario intenta guardar en blanco.
  * **Nombre del vendedor:** si se ingresa texto, validar mínimo 2 caracteres; mostrar mensaje claro si es inválido.
  * **Confirmación en acciones destructivas:** pedir confirmación breve antes de quitar el logotipo o la firma guardada.
  * **Feedback:** `BlocListener<SessionBloc, SessionState>` con `listenWhen` para mostrar `SnackBar` de éxito o error, más indicador de carga sutil cuando `state.isBusy`.

---

### Pantalla 3 — `CreateRemissionPage` (`lib/Presentation/pages/create_remission_page.dart`)
* **Ruta:** `AppRoutes.createRemission` (`/create-remission`) · **Barra inferior:** Visible (Tab 1).
* **BLoCs:** `RemformBloc` + `DeviceActionBloc` (provistos por ruta) + `SessionBloc` (global). *(Los modales de crear cliente/producto proveen temporalmente `di.sl<ClientBloc>()` o `di.sl<ProductBloc>()`).*
* **Estructura visual (Scrollable con barra de cierre fija al fondo):**
  1. **AppBar limpia:** Título *"Nueva Remisión"* + chip en `navyPrimary` con **`Folio #${remformState.nextFolio}`** y botón de limpiar borrador (con diálogo de confirmación si ya hay datos capturados).
  2. **Sección 1 — Cliente (Obligatorio):**
     * Si no hay cliente seleccionado: tarjeta tocable con borde `petrolBorder` y texto *"Seleccionar cliente"*.
     * Si hay cliente: tarjeta con nombre, ubicación y botón *"Cambiar"*.
     * Al tocar abre un **Modal Selector de Clientes**: buscador en tiempo real sobre `availableClients` + botón fijo **"+ Nuevo cliente"** (abre `ClientFormSheet`; al crear, dispara `RefreshFormCatalogsEvent(autoSelectClient: created)` en `RemformBloc`).
  3. **Sección 2 — Productos / Partidas (Obligatorio, mín. 1):**
     * Lista de `remformState.lines` (`RemissionLineDraft`): cada fila muestra nombre del producto, cantidad + unidad (`SaleMethod`), precio unitario aplicado (con etiqueta pequeña si difiere del precio sugerido), nota opcional si existe y subtotal a la derecha.
     * Tocar una fila abre `LineItemEditorSheet` en modo edición (`UpdateRemissionLineEvent`); ícono de bote de basura la elimina (`RemoveRemissionLineEvent`).
     * Botón ancho secundario en `petrolLight` / texto `petrolAccent`: **"+ Agregar producto"** → abre **Modal Selector de Productos** (buscador en tiempo real + botón **"+ Nuevo producto"** que abre `ProductFormSheet` y refresca catálogos). Al elegir un producto, abre `LineItemEditorSheet` → `AddRemissionLineEvent`.
  4. **Sección 3 — Evidencia Fotográfica (Opcional):**
     * Si no hay foto: dos botones compactos en fila (*"Tomar foto"* → `ImageCaptureSource.camera` y *"Galería"* → `ImageCaptureSource.gallery`).
     * Si `deviceState.hasEvidencePhoto`: miniatura de la foto (`AppImageViewer`) con botones *"Cambiar"* y *"Quitar"* (`RemoveEvidencePhotoEvent`).
  5. **Sección 4 — Firmas (Ambas obligatorias):**
     * **Firma del Vendedor:** Muestra automáticamente la firma guardada en `sessionState.user?.userSignatureUrl` (o `deviceState.sellerSignaturePath` si firmó al momento) con badge verde *"Lista"*. Si no tiene firma en perfil, muestra aviso ámbar y botón *"Firmar ahora"* → abre `SignaturePadModal` (`SignatureOwner.seller`).
     * **Firma del Cliente:** Recuadro grande tocable. Si falta, botón destacado *"Pedir firma del cliente"* → abre `SignaturePadModal` (**80% de pantalla**, `SignatureOwner.client` → `SaveRemissionSignatureEvent`). Si ya firmó, muestra la vista previa del trazo con check verde y botón *"Repetir"*.
  6. **Barra fija inferior (pegada arriba de la `NavigationBar`):**
     * A la izquierda: etiqueta *"Total"* y monto grande `remformState.totalAmount` (`tabularFigures`).
     * A la derecha: botón verde `successGreen` **"Guardar Remisión"** (deshabilitado solo mientras `isSubmitting` o `deviceState.isBusy`).
* **Validaciones y mensajes al usuario (CRÍTICO):**
  * Al presionar **"Guardar Remisión"**, validar en orden y mostrar un `SnackBar` claro en `dangerRed` indicando exactamente qué falta antes de guardar (o dejar que `RemformBloc` lo valide y mostrar su `errorMessage`):
    1. Falta seleccionar cliente → *"Selecciona un cliente antes de guardar la remisión."*
    2. Falta agregar productos → *"Agrega al menos un producto a la remisión."*
    3. Falta firma del vendedor → *"Falta la firma del vendedor. Fírmala aquí o configúrala en tu perfil."*
    4. Falta firma del cliente → *"Falta la firma de conformidad del cliente."*
  * Mostrar `BlocListener` tanto en `RemformBloc` como en `DeviceActionBloc` para notificar errores de cámara, firma vacía o fallos de guardado.
* **Reacciones clave (`BlocListener`):**
  * Cuando `remformState.status == RemissionFormStatus.submitted` y `createdRemission != null`:
    1. `context.read<DeviceActionBloc>().add(const ResetDeviceActionStateEvent())`
    2. `context.read<RemformBloc>().add(const ResetRemissionFormEvent())`
    3. `context.push(AppRoutes.pdfPreview, extra: PdfPreviewArgs(remission: createdRemission, clientLocation: selectedClient?.locationClient))`
  * Si el usuario descarta manualmente el borrador: `DiscardDraftMediaEvent()` + `ResetRemissionFormEvent()`.

---

### Pantalla 4 — `SearchPage` (`lib/Presentation/pages/search_page.dart`)
* **Ruta:** `AppRoutes.search` (`/search`) · **Barra inferior:** Visible (Tab 2).
* **BLoCs:** `ClientBloc` + `ProductBloc` + `HistorialBloc` (los 3 provistos por ruta).
* **Estructura visual (dos estados claros según si la barra tiene texto o está vacía):**
  1. **Barra de búsqueda global fija arriba:** Campo redondeado con ícono lupa, placeholder *"Buscar cliente, producto o folio..."* y botón `X` para limpiar. Al escribir (con **debounce de 300 ms**), despacha simultáneamente:
     * `ClientBloc` → `SearchClientEvent(query)`
     * `ProductBloc` → `SearchProductsEvent(query)`
     * `HistorialBloc` → `SearchHistoryEvent(query)`
  2. **Estado A — Buscador vacío (Directorio de accesos):**
     * Título *"Explorar catálogos e historial"*.
     * **3 tarjetas grandes claras** con ícono en `petrolLight`, título, conteo de registros y flecha:
       * **Clientes** → `context.go(AppRoutes.clients)`
       * **Productos** → `context.go(AppRoutes.products)`
       * **Remisiones** → `context.go(AppRoutes.remissionsHistory)`
  3. **Estado B — Buscador con texto (Resultados globales agrupados):**
     * Muestra hasta 3 secciones limpias (ocultando las que tengan 0 resultados):
       * **Clientes encontrados:** Al tocar abre `ClientFormSheet` en modo edición.
       * **Remisiones encontradas** *(por nombre de cliente o folio)*: Usa `RemissionCard`; al tocar abre `PdfPreviewPage`.
       * **Productos encontrados:** Muestra nombre, precio sugerido y método de venta; al tocar abre `ProductFormSheet`.
* **Validaciones y mensajes al usuario:**
  * Si la búsqueda no arroja resultados en ninguna de las 3 categorías: mostrar `EmptyStateView` claro (*"No encontramos coincidencias para '$query'"*) con botón para limpiar la búsqueda.
  * Mostrar `SnackBar` si alguno de los 3 BLoCs emite un `errorMessage`.

---

### Pantalla 5 — `ClientsPage` (`lib/Presentation/pages/clients_page.dart`)
* **Ruta:** `AppRoutes.clients` (`/search/clients`) · **Barra inferior:** Visible (subruta de Tab 2, con botón atrás en AppBar).
* **BLoCs:** `ClientBloc` (provisto por ruta) + `SessionBloc` (lectura de `account.id`).
* **Estructura visual:**
  * AppBar con título *"Clientes"*.
  * Barra de búsqueda local fija arriba (*"Buscar por nombre, dirección o #..."* → `SearchClientEvent` con debounce 250 ms).
  * Lista de tarjetas de cliente: badge `#${client.identificationNumber}`, `clientName` en negrita, `locationClient` con ícono de pin en `textSecondary`, y acciones discretas para **Editar** y **Eliminar**.
  * **FAB `+`** en `petrolAccent` → abre `ClientFormSheet` pasando el `ClientBloc` activo vía `BlocProvider.value`.
* **Validaciones y mensajes al usuario:**
  * **Alta/Edición:** `ClientFormSheet` valida nombre y ubicación obligatorios antes de enviar.
  * **Eliminar (*Soft Delete*):** Diálogo de confirmación obligatorio: *"Este cliente dejará de aparecer en nuevas remisiones, pero tus notas anteriores quedarán intactas."* → `DeleteClientEvent(client)`.
  * **Estados vacíos:** Distinguir entre *"Aún no tienes clientes registrados"* (con botón para crear) y *"Sin clientes que coincidan con tu búsqueda"*.
  * **Feedback:** `BlocListener<ClientBloc, ClientState>` mostrando `SnackBar` para `successMessage` y `errorMessage`.

---

### Pantalla 6 — `ProductsPage` (`lib/Presentation/pages/products_page.dart`)
* **Ruta:** `AppRoutes.products` (`/search/products`) · **Barra inferior:** Visible (subruta de Tab 2, con botón atrás en AppBar).
* **BLoCs:** `ProductBloc` (provisto por ruta) + `SessionBloc` (lectura de `account.id`).
* **Estructura visual:**
  * AppBar con título *"Productos"*.
  * Barra de búsqueda local (*"Buscar producto o #..."* → `SearchProductsEvent` con debounce 250 ms).
  * Lista de tarjetas de producto: badge `#${product.identificationNumber}`, `name`, chip en `petrolLight` con el `saleMethod` (`Unidad`, `Peso` + `weightKg kg`, o `Metro`), precio sugerido formateado (`tabularFigures`), descripción breve (máx. 1 línea) y acciones **Editar** / **Eliminar**.
  * **FAB `+`** en `petrolAccent` → abre `ProductFormSheet` pasando el `ProductBloc` activo vía `BlocProvider.value`.
* **Validaciones y mensajes al usuario:**
  * **Alta/Edición:** `ProductFormSheet` valida nombre, precio numérico `>= 0` y exige `weightKg > 0` únicamente cuando `saleMethod == SaleMethod.Peso`.
  * **Eliminar (*Soft Delete*):** Diálogo de confirmación protector de historial → `DeleteProductEvent(product)`.
  * **Estados vacíos y Feedback:** Igual que `ClientsPage`, con `BlocListener<ProductBloc, ProductState>` para `SnackBar` de éxito/error.

---

### Pantalla 7 — `RemissionsHistoryPage` (`lib/Presentation/pages/remissions_history_page.dart`)
* **Ruta:** `AppRoutes.remissionsHistory` (`/search/remissions`) · **Barra inferior:** Visible (subruta de Tab 2, con botón atrás en AppBar).
* **BLoCs:** `HistorialBloc` (provisto por ruta).
* **Estructura visual:**
  * AppBar con título *"Remisiones"*.
  * Barra de búsqueda local (*"Buscar por cliente o folio (#0001)..."* → `SearchHistoryEvent` con debounce 300 ms).
  * `RefreshIndicator` (`LoadHistoryEvent(isRefresh: true)`) + `ListView.builder` con `ScrollController`: al llegar al **85%** del scroll dispara `LoadMoreHistoryEvent()`.
  * Usa `RemissionCard` para cada registro; al final muestra un `CircularProgressIndicator` pequeño mientras `state.isLoadingMore` es `true`.
  * **Sin botones de editar ni borrar** (integridad contable). Al tocar cualquier tarjeta navega a `context.push(AppRoutes.pdfPreview, extra: PdfPreviewArgs(remission: item))`.
* **Validaciones y mensajes al usuario:**
  * Distinguir estado vacío inicial (*"Aún no tienes remisiones registradas"*) vs. búsqueda sin coincidencias (*"No se encontraron remisiones para '$query'"*).
  * `BlocListener<HistorialBloc, HistorialState>` mostrando `SnackBar` de error si falla la carga o la paginación.

---

### Pantalla 8 — `PdfPreviewPage` (`lib/Presentation/pages/pdf_preview_page.dart`)
* **Ruta:** `AppRoutes.pdfPreview` (`/pdf-preview`) · **Barra inferior:** Oculta (pantalla completa).
* **BLoCs:** `PdfGenerateBloc` + `HistorialBloc` (provistos por ruta) + `SessionBloc` (lectura de `user.userName`).
* **Estructura visual:**
  * AppBar en `navyPrimary` (texto blanco): título *"Nota #${remission.folio}"* + botón cerrar/volver.
  * **Cuerpo principal:**
    * Si llegó solo `remissionId` y aún carga desde `HistorialBloc`, muestra cargador y en `BlocListener` dispara `GeneratePdfPreviewEvent` en cuanto `selectedRemission != null`.
    * Mientras `pdfState.status == PdfGenerateStatus.generating`, muestra cargador con texto *"Generando comprobante PDF..."*.
    * Cuando `pdfState.hasPdfReady`, renderiza `PdfPreview` del paquete `printing` (`build: (_) async => pdfState.pdfBytes!`, ocultando controles innecesarios como cambio de formato/orientación).
  * **Barra inferior fija:** Botón grande en `petrolAccent`: **"Compartir PDF (WhatsApp / Otros)"** con ícono `Icons.share_rounded`. Despacha `SharePdfEvent` reutilizando los bytes cacheados.
  * **Limpieza al salir (`dispose`):** Dispara `ResetPdfStateEvent()` para liberar la memoria RAM del PDF.
* **Validaciones y mensajes al usuario:**
  * Si `args == null` o falla la carga por ID: mostrar mensaje claro de error con botón *"Volver"*.
  * Si falla la generación o compartición (`PdfGenerateStatus.error`): mostrar vista de error amigable con el `errorMessage` y botón **"Reintentar"** (`GeneratePdfPreviewEvent`).
  * Deshabilitar el botón *"Compartir"* mientras `pdfState.isBusy` o `!pdfState.hasPdfReady`.

---

Espera a que te diga que paso realizar tomando en cuenta siempre las reglas.

1. **Paso 1 — Tema:** Crear `lib/Presentation/theme/app_theme.dart` (paleta Azul Marino + Azul Petróleo) y conectarlo en `main.dart`.
2. **Paso 2 — Widgets base:** Crear `app_image_viewer.dart`, `empty_state_view.dart`, `remission_card.dart` y `signature_pad_modal.dart`.
3. **Paso 3 — Formularios modales:** Crear `client_form_sheet.dart`, `product_form_sheet.dart` y `line_item_editor_sheet.dart`.
4. **Paso 4 — `ProfilePage`:** Conectar en `AppRouter`. Probar validaciones de nombre, subir logo, cambiar nombre del vendedor y guardar firma fija.
5. **Paso 5 — `HomePage`:** Conectar en `AppRouter`. Probar tarjeta de negocio, atajo a Perfil, botón Crear y estado vacío/lista de últimas 10 remisiones.
6. **Paso 6 — `ClientsPage` y `ProductsPage`:** Conectar en `AppRouter`. Probar CRUD completo, validaciones, buscador local, campo condicional `Peso` y Soft Delete.
7. **Paso 7 — `RemissionsHistoryPage` y `SearchPage`:** Conectar en `AppRouter`. Probar las 3 tarjetas de acceso, el buscador global simultáneo y el scroll infinito.
8. **Paso 8 — `PdfPreviewPage`:** Conectar en `AppRouter`. Probar renderizado, manejo de errores y compartición.
9. **Paso 9 — `CreateRemissionPage`:** Conectar en `AppRouter` (la pantalla estrella). Probar todas las validaciones de campos faltantes y el flujo completo extremo a extremo.