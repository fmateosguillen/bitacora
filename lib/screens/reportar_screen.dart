import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../widgets/comunes.dart';
import '../textos.dart';

/// Formulario sencillo para avisar de un fallo o de un dato equivocado.
/// Prepara el aviso y lo abre en GitHub ya rellenado. Si la persona no
/// tiene cuenta, puede copiar el texto y mandarlo por donde quiera.
class ReportarScreen extends StatefulWidget {
  const ReportarScreen({super.key, this.tipoInicial = 'dato'});

  final String tipoInicial;

  @override
  State<ReportarScreen> createState() => _ReportarScreenState();
}

const _tipos = <String, String>{
  'dato': tr('Un dato está mal o falta'),
  'app': tr('La app falla o se ve mal'),
  'idea': tr('Tengo una idea'),
};

class _ReportarScreenState extends State<ReportarScreen> {
  late String _tipo = widget.tipoInicial;
  final _que = TextEditingController();
  final _donde = TextEditingController();
  final _fuente = TextEditingController();

  @override
  void dispose() {
    _que.dispose();
    _donde.dispose();
    _fuente.dispose();
    super.dispose();
  }

  String get _titulo {
    final que = _que.text.trim().replaceAll('\n', ' ');
    final corto = que.length > 70 ? '${que.substring(0, 70)}…' : que;
    return '[${_tipos[_tipo]}] $corto';
  }

  String get _cuerpo {
    final b = StringBuffer()
      ..writeln('**Qué pasa:**')
      ..writeln(_que.text.trim())
      ..writeln();
    if (_donde.text.trim().isNotEmpty) {
      b
        ..writeln('**Dónde lo he visto:**')
        ..writeln(_donde.text.trim())
        ..writeln();
    }
    if (_fuente.text.trim().isNotEmpty) {
      b
        ..writeln('**Fuente que lo demuestra:**')
        ..writeln(_fuente.text.trim())
        ..writeln();
    }
    b.writeln('_Enviado desde Bitácora ${versionApp}_');
    return b.toString();
  }

  bool get _listo => _que.text.trim().length >= 5;

  void _enviar() {
    final etiqueta = switch (_tipo) {
      'dato' => 'dato',
      'app' => 'fallo',
      _ => 'idea',
    };
    final url = Uri.parse('$repoUrl/issues/new').replace(
      queryParameters: {'title': _titulo, 'body': _cuerpo, 'labels': etiqueta},
    );
    abrirEnlace(context, url.toString());
  }

  Future<void> _copiar() async {
    await Clipboard.setData(ClipboardData(text: '$_titulo\n\n$_cuerpo'));
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text(tr('Texto copiado'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final t = Tinta.of(context);
    InputDecoration deco(String etiqueta, String pista) => InputDecoration(
      labelText: etiqueta,
      hintText: pista,
      border: const OutlineInputBorder(),
      alignLabelWithHint: true,
    );
    return Scaffold(
      appBar: AppBar(title: const Text(tr('Reportar un fallo'))),
      body: ListView(
        padding: margenLista(context, 20, 8, 20),
        children: [
          Text(
            tr('Gracias por ayudarnos a que Bitácora sea fiable. Cuéntanos qué has '
            'visto con tus palabras: no hace falta saber de informática.'),
            style: tt.bodyLarge,
          ),
          const TituloSeccion(tr('¿Qué quieres contarnos?')),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final e in _tipos.entries)
                ChoiceChip(
                  label: Text(e.value),
                  selected: _tipo == e.key,
                  onSelected: (_) => setState(() => _tipo = e.key),
                ),
            ],
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _que,
            minLines: 3,
            maxLines: 8,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() {}),
            decoration: deco(
              tr('Qué pasa'),
              'Ej.: «Pone que Compromís tiene 3 escaños y el BOE dice 2»',
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _donde,
            textCapitalization: TextCapitalization.sentences,
            decoration: deco(
              tr('Dónde lo has visto (opcional)'),
              'Ej.: Rumbo › Compromís',
            ),
          ),
          if (_tipo == 'dato') ...[
            const SizedBox(height: 14),
            TextField(
              controller: _fuente,
              keyboardType: TextInputType.url,
              decoration: deco(
                tr('Enlace a una fuente (opcional)'),
                tr('Ej.: la página del BOE o de un periódico'),
              ),
            ),
          ],
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _listo ? _enviar : null,
            icon: const Icon(Icons.send_outlined),
            label: const Text(tr('Enviar')),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _listo ? _copiar : null,
            icon: const Icon(Icons.copy_outlined),
            label: const Text(tr('Copiar el texto')),
          ),
          const SizedBox(height: 16),
          Text(
            tr('Al pulsar «Enviar» se abre GitHub, la web donde está el código de '
            'la app, con tu aviso ya escrito. Allí se publica y cualquiera puede '
            'ver cómo se resuelve. Hace falta una cuenta gratuita de GitHub. Si '
            'no la tienes, copia el texto y compártelo por donde prefieras.'),
            style: TextStyle(color: t.suave, fontSize: 14),
          ),
          const SizedBox(height: 8),
          Text(
            tr('No escribas datos personales: el aviso es público.'),
            style: TextStyle(color: t.suave, fontSize: 14),
          ),
        ],
      ),
    );
  }
}
