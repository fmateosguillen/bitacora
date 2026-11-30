import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Paleta «Cuaderno de a bordo».
class Paleta {
  // Día: papel marfil y tinta azul marino.
  static const papel = Color(0xFFF4EFE3);
  static const papelHoja = Color(0xFFFBF8F1);
  static const tinta = Color(0xFF1B2A41);
  static const tintaSuave = Color(0xFF4E5A6E);
  static const linea = Color(0xFFDCD2BD);
  static const laton = Color(0xFF9A6B1F); // detalle de latón, acento

  // Noche: «guardia nocturna».
  static const noche = Color(0xFF0F1A2A);
  static const nocheHoja = Color(0xFF17243A);
  static const crema = Color(0xFFEDE4CF);
  static const cremaSuave = Color(0xFFB9B2A2);
  static const lineaNoche = Color(0xFF2A3A55);
  static const latonNoche = Color(0xFFD9A955);

  // Estados de promesas (siempre acompañados de icono y texto).
  static const gris = Color(0xFF8A8F98);
  static const amarillo = Color(0xFFC99A06);
  static const verde = Color(0xFF2E7D4F);
}

/// Colores que dependen del modo, para usarlos desde los widgets.
class Tinta extends ThemeExtension<Tinta> {
  final Color hoja;
  final Color texto;
  final Color suave;
  final Color linea;
  final Color acento;

  const Tinta({
    required this.hoja,
    required this.texto,
    required this.suave,
    required this.linea,
    required this.acento,
  });

  static Tinta of(BuildContext c) => Theme.of(c).extension<Tinta>()!;

  @override
  Tinta copyWith({
    Color? hoja,
    Color? texto,
    Color? suave,
    Color? linea,
    Color? acento,
  }) => Tinta(
    hoja: hoja ?? this.hoja,
    texto: texto ?? this.texto,
    suave: suave ?? this.suave,
    linea: linea ?? this.linea,
    acento: acento ?? this.acento,
  );

  @override
  Tinta lerp(ThemeExtension<Tinta>? other, double t) => this;
}

ThemeData _tema({required bool oscuro}) {
  final fondo = oscuro ? Paleta.noche : Paleta.papel;
  final hoja = oscuro ? Paleta.nocheHoja : Paleta.papelHoja;
  final texto = oscuro ? Paleta.crema : Paleta.tinta;
  final suave = oscuro ? Paleta.cremaSuave : Paleta.tintaSuave;
  final linea = oscuro ? Paleta.lineaNoche : Paleta.linea;
  final acento = oscuro ? Paleta.latonNoche : Paleta.laton;

  final cuerpo = GoogleFonts.atkinsonHyperlegibleTextTheme(
    ThemeData(brightness: oscuro ? Brightness.dark : Brightness.light)
        .textTheme,
  ).apply(bodyColor: texto, displayColor: texto);

  TextStyle serif(double size, {FontWeight w = FontWeight.w600}) =>
      GoogleFonts.fraunces(
        fontSize: size,
        fontWeight: w,
        color: texto,
        height: 1.2,
      );

  final textTheme = cuerpo.copyWith(
    displaySmall: serif(34),
    headlineMedium: serif(28),
    headlineSmall: serif(24),
    titleLarge: serif(21),
    titleMedium: cuerpo.titleMedium?.copyWith(
      fontSize: 18,
      fontWeight: FontWeight.w700,
    ),
    bodyLarge: cuerpo.bodyLarge?.copyWith(fontSize: 18, height: 1.5),
    bodyMedium: cuerpo.bodyMedium?.copyWith(fontSize: 16, height: 1.5),
    labelLarge: cuerpo.labelLarge?.copyWith(
      fontSize: 16,
      fontWeight: FontWeight.w700,
    ),
  );

  final scheme =
      ColorScheme.fromSeed(
        seedColor: Paleta.tinta,
        brightness: oscuro ? Brightness.dark : Brightness.light,
      ).copyWith(
        primary: oscuro ? Paleta.crema : Paleta.tinta,
        onPrimary: oscuro ? Paleta.noche : Paleta.papel,
        secondary: acento,
        surface: fondo,
        onSurface: texto,
        outline: linea,
      );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: fondo,
    textTheme: textTheme,
    dividerColor: linea,
    appBarTheme: AppBarTheme(
      backgroundColor: fondo,
      foregroundColor: texto,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: serif(22),
    ),
    cardTheme: CardThemeData(
      color: hoja,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: BorderSide(color: linea),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: hoja,
      indicatorColor: acento.withValues(alpha: 0.22),
      height: 72,
      labelTextStyle: WidgetStatePropertyAll(
        cuerpo.labelMedium?.copyWith(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: texto,
        ),
      ),
      iconTheme: WidgetStatePropertyAll(IconThemeData(color: texto)),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: hoja,
      side: BorderSide(color: linea),
      labelStyle: cuerpo.labelLarge?.copyWith(
        fontSize: 15,
        height: 1.25,
        color: texto,
      ),
      // Aire arriba y abajo para que el texto no se recorte al agrandar la letra.
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      labelPadding: const EdgeInsets.symmetric(horizontal: 6),
    ),
    extensions: [
      Tinta(
        hoja: hoja,
        texto: texto,
        suave: suave,
        linea: linea,
        acento: acento,
      ),
    ],
  );
}

final temaDia = _tema(oscuro: false);
final temaNoche = _tema(oscuro: true);

/// Tipografía propia del logo «Bitácora». Solo se usa en el nombre.
TextStyle estiloLogo(BuildContext context, {double size = 28}) =>
    GoogleFonts.imFellEnglishSc(
      fontSize: size,
      color: Tinta.of(context).texto,
      height: 1.0,
      letterSpacing: 0.5,
    );
