import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../avisos_push.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import 'partidos_screen.dart';
import 'reportar_screen.dart';
import 'territorios_screen.dart';
import 'tutorial_screen.dart';

class AjustesScreen extends StatelessWidget {
  const AjustesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final d = st.datos;
    final t = Tinta.of(context);
    final tt = Theme.of(context).textTheme;
    return ListView(
      padding: margenLista(context),
      children: [
        Text('Ajustes', style: tt.headlineMedium),
        const TituloSeccion('Tamaño de letra'),
        Row(
          children: [
            const Text('A', style: TextStyle(fontSize: 14)),
            Expanded(
              child: Slider(
                value: st.escalaTexto,
                min: 0.9,
                max: 1.6,
                divisions: 7,
                label: '${(st.escalaTexto * 100).round()} %',
                onChanged: st.setEscala,
              ),
            ),
            const Text('A', style: TextStyle(fontSize: 26)),
          ],
        ),
        const TituloSeccion('Apariencia'),
        SegmentedButton<ThemeMode>(
          segments: const [
            ButtonSegment(value: ThemeMode.system, label: Text('Auto')),
            ButtonSegment(value: ThemeMode.light, label: Text('Día')),
            ButtonSegment(value: ThemeMode.dark, label: Text('Noche')),
          ],
          selected: {st.modo},
          onSelectionChanged: (s) => st.setModo(s.first),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Modo daltonismo'),
          subtitle: const Text(
            'Cambia el verde y el amarillo de las promesas por azul y naranja, '
            'y separa a cada partido en las barras de escaños.',
          ),
          value: st.daltonismo,
          onChanged: st.setDaltonismo,
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Dibujos en las noticias'),
          subtitle: const Text(
            'Un mapa o un dibujo encima de cada noticia. Quítalos si prefieres '
            'ver solo texto.',
          ),
          value: st.dibujos,
          onChanged: st.setDibujos,
        ),
        const TituloSeccion('Tu zona'),
        Text(
          'Elige si quieres verlo todo o solo lo de tu provincia, tu '
          'comunidad o lo que afecta a toda España.',
          style: TextStyle(color: t.suave),
        ),
        const SizedBox(height: 8),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.place_outlined),
          title: Text(st.resumenZona),
          subtitle: const Text('Toca para cambiarlo'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const TerritoriosScreen()),
          ),
        ),
        const TituloSeccion('Partidos que sigues'),
        Text(
          'Recibirás avisos de lo que les afecte. Puedes no elegir ninguno.',
          style: TextStyle(color: t.suave),
        ),
        const SizedBox(height: 8),
        if (d != null && st.partidosSeguidos.isNotEmpty)
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final p in d.congreso.partidos.where(
                (p) => st.partidosSeguidos.contains(p.id),
              ))
                PartidoMarca(p.id),
            ],
          ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          icon: const Icon(Icons.groups_outlined),
          label: Text('Ver los ${d?.congreso.partidos.length ?? ''} partidos'),
          onPressed: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const PartidosScreen())),
        ),
        const TituloSeccion('Avisos'),
        for (final e in tiposAviso.entries)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(e.value),
            value: st.avisos.contains(e.key),
            onChanged: (_) => st.alternarAviso(e.key),
          ),
        Text(
          AvisosPush.disponible
              ? 'Te avisamos en el móvil de lo nuevo que elijas aquí, solo de tu '
                    'zona. De las noticias de partidos, solo de los que sigues.'
              : 'Las notificaciones llegarán en una próxima versión. Tus '
                    'preferencias ya quedan guardadas.',
          style: TextStyle(color: t.suave, fontSize: 14),
        ),
        const TituloSeccion('Sobre Bitácora'),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.fact_check_outlined),
          title: const Text('Cómo verificamos la información'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const MetodologiaScreen())),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.school_outlined),
          title: const Text('Ver la guía de la app'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (ctx) =>
                  TutorialScreen(alTerminar: () => Navigator.of(ctx).pop()),
            ),
          ),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.flag_outlined),
          title: const Text('Reportar un fallo'),
          subtitle: const Text('Un dato mal, algo que falta o la app falla'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const ReportarScreen()),
          ),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.code),
          title: const Text('Código abierto'),
          subtitle: const Text('github.com/fmateosguillen/bitacora'),
          trailing: const Icon(Icons.open_in_new),
          onTap: () => abrirEnlace(context, repoUrl),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.privacy_tip_outlined),
          title: const Text('Política de privacidad'),
          subtitle: const Text('No pedimos cuenta ni guardamos datos tuyos'),
          trailing: const Icon(Icons.open_in_new),
          onTap: () => abrirEnlace(context, privacidadUrl),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(
            st.actualizando ? Icons.sync : Icons.cloud_done_outlined,
          ),
          title: Text(st.actualizando ? 'Actualizando…' : 'Buscar novedades'),
          subtitle: st.ultimaActualizacion == null
              ? null
              : Text(
                  'Última: ${TimeOfDay.fromDateTime(st.ultimaActualizacion!).format(context)}',
                ),
          onTap: () async {
            final ok = await st.actualizar();
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    ok
                        ? 'Datos al día'
                        : 'Sin conexión. Mostramos lo último guardado.',
                  ),
                ),
              );
            }
          },
        ),
        const SizedBox(height: 16),
        Center(
          child: Text(
            'Bitácora $versionApp · el diario de a bordo de la política española\n'
            'Proyecto independiente. No es una app oficial del Gobierno ni de '
            'ninguna institución.',
            textAlign: TextAlign.center,
            style: TextStyle(color: t.suave, fontSize: 13),
          ),
        ),
      ],
    );
  }
}

class MetodologiaScreen extends StatelessWidget {
  const MetodologiaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    Widget p(String s) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(s, style: tt.bodyLarge),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Cómo verificamos')),
      body: ListView(
        padding: margenLista(context, 20, 8, 20),
        children: [
          const TituloSeccion('La regla de oro'),
          p(
            'Un hecho entra en Bitácora solo si lo respalda un documento oficial '
            '(BOE, Congreso, Senado, Moncloa, Ministerio del Interior, Casa Real) '
            'o si lo confirman al menos tres medios de líneas editoriales distintas '
            'y el propio protagonista.',
          ),
          p('Los rumores, las fuentes anónimas y las encuestas nunca entran.'),
          const TituloSeccion('Los sellos'),
          Row(children: const [Sello('oficial')]),
          const SizedBox(height: 6),
          p('El dato sale de un documento oficial, que enlazamos.'),
          Row(children: const [Sello('contrastado')]),
          const SizedBox(height: 6),
          p(
            'Aún no hay documento oficial: lo cuentan varios medios de líneas '
            'distintas, o el propio protagonista y la prensa. Si se espera un '
            'documento concreto (un decreto en el BOE o en un boletín '
            'autonómico, una resolución de un tribunal…), lo indicamos en '
            'Fuentes, lo buscamos cada mañana durante un mes y, si sale, lo '
            'enlazamos y el sello pasa a «Oficial».',
          ),
          const TituloSeccion('Quién hace Bitácora'),
          p(
            'Bitácora es un proyecto independiente y sin ánimo de lucro. No es '
            'una app oficial: no representa al Gobierno, a las Cortes ni a '
            'ninguna institución o partido, y no recibe dinero de ninguno.',
          ),
          p(
            'La información oficial sale de fuentes públicas, sobre todo el '
            'Boletín Oficial del Estado (boe.es), el Congreso (congreso.es), el '
            'Senado (senado.es) y La Moncloa (lamoncloa.gob.es). Cada hecho '
            'enlaza a su documento original.',
          ),
          const TituloSeccion('Neutralidad'),
          p(
            'Todos los partidos tienen el mismo espacio, la misma plantilla y el '
            'mismo tamaño. Los ordenamos por número de escaños.',
          ),
          p(
            'No opinamos si algo es bueno o malo. Explicamos qué hace y qué dicen '
            'quienes lo defienden y quienes lo critican, con sus propias palabras.',
          ),
          p(
            'Contrastamos con prensa de distintas líneas: El País, elDiario.es, '
            'Público, El Confidencial, La Vanguardia, 20minutos, El Mundo, ABC, '
            'La Razón y El Español, además de las agencias EFE y Europa Press.',
          ),
          const TituloSeccion('Errores'),
          p(
            'Si nos equivocamos, lo corregimos y lo dejamos anotado con la fecha y '
            'el motivo. Todo el historial de cambios es público en GitHub.',
          ),
          p(
            '¿Has visto un dato mal, algo que falta o un fallo de la app? '
            'Cuéntanoslo y lo revisamos.',
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const ReportarScreen()),
              ),
              icon: const Icon(Icons.flag_outlined),
              label: const Text('Reportar un fallo'),
            ),
          ),
          const TituloSeccion('Código abierto'),
          p(
            'Bitácora es de código abierto: todo lo que hace la app, y todos los '
            'datos que muestra, se pueden leer, revisar y copiar libremente. '
            'Así cualquiera puede comprobar que no escondemos nada.',
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: () => abrirEnlace(context, repoUrl),
              icon: const Icon(Icons.code),
              label: const Text('Ver el código en GitHub'),
            ),
          ),
        ],
      ),
    );
  }
}
