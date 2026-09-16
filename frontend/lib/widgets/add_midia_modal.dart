import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/midia.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'common.dart';

typedef BuscarExternoFn = Future<List<ResultadoBuscaCatalogo>?> Function({required String titulo, required TipoMidia tipo});
typedef AdicionarExternoFn = Future<bool> Function({required OrigemMidia origem, required String idExterno, required TipoMidia tipo});
typedef AdicionarManualFn = Future<bool> Function({
  required TipoMidia tipo,
  required String titulo,
  String? tituloOriginal,
  String? sinopse,
  String? capaUrl,
  int? ano,
  int? duracaoMinutos,
});

Future<void> showAddMidiaModal({
  required BuildContext context,
  required AppColors colors,
  required BuscarExternoFn onBuscarExterno,
  required AdicionarExternoFn onAdicionarExterno,
  required AdicionarManualFn onAdicionarManual,
}) {
  return showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (context) => _AddMidiaModalContent(
      colors: colors,
      onBuscarExterno: onBuscarExterno,
      onAdicionarExterno: onAdicionarExterno,
      onAdicionarManual: onAdicionarManual,
    ),
  );
}

class _AddMidiaModalContent extends StatefulWidget {
  final AppColors colors;
  final BuscarExternoFn onBuscarExterno;
  final AdicionarExternoFn onAdicionarExterno;
  final AdicionarManualFn onAdicionarManual;

  const _AddMidiaModalContent({
    required this.colors,
    required this.onBuscarExterno,
    required this.onAdicionarExterno,
    required this.onAdicionarManual,
  });

  @override
  State<_AddMidiaModalContent> createState() => _AddMidiaModalContentState();
}

class _AddMidiaModalContentState extends State<_AddMidiaModalContent> {
  bool _isCustomTab = false;

  TipoMidia _tipoBusca = TipoMidia.filme;
  final _tituloBuscaController = TextEditingController();
  List<ResultadoBuscaCatalogo>? _resultados;
  bool _buscando = false;
  bool _adicionando = false;

  final _formKey = GlobalKey<FormState>();
  TipoMidia _tipoManual = TipoMidia.filme;
  final _tituloController = TextEditingController();
  final _tituloOriginalController = TextEditingController();
  final _sinopseController = TextEditingController();
  final _capaController = TextEditingController();
  final _anoController = TextEditingController();
  final _duracaoController = TextEditingController();

  @override
  void dispose() {
    _tituloBuscaController.dispose();
    _tituloController.dispose();
    _tituloOriginalController.dispose();
    _sinopseController.dispose();
    _capaController.dispose();
    _anoController.dispose();
    _duracaoController.dispose();
    super.dispose();
  }

  Future<void> _buscar() async {
    final titulo = _tituloBuscaController.text.trim();
    if (titulo.isEmpty) return;
    setState(() {
      _buscando = true;
      _resultados = null;
    });
    final resultados = await widget.onBuscarExterno(titulo: titulo, tipo: _tipoBusca);
    if (!mounted) return;
    setState(() {
      _buscando = false;
      _resultados = resultados ?? [];
    });
  }

  Future<void> _escolherResultado(ResultadoBuscaCatalogo r) async {
    setState(() => _adicionando = true);
    final ok = await widget.onAdicionarExterno(origem: r.origem, idExterno: r.idExterno, tipo: r.tipo);
    if (!mounted) return;
    setState(() => _adicionando = false);
    if (!ok) _mostrarErro();
  }

  Future<void> _confirmarRemoverResultado(Midia midia) async {
    final colors = widget.colors;
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: colors.surface,
        title: Text('Remover título?', style: AppText.display(color: colors.textPrimary, fontSize: 16)),
        content: Text('Deseja remover "${midia.titulo}" da lista?',
            style: AppText.body(color: colors.textSecondary, fontSize: 13)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text('Cancelar', style: AppText.body(color: colors.textMuted, fontSize: 13)),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text('Remover', style: AppText.body(color: colors.accent, fontSize: 13, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (confirmar != true || !mounted) return;
    setState(() => _adicionando = true);
    final ok = await context.read<AppState>().removerMidia(midia.id);
    if (!mounted) return;
    setState(() => _adicionando = false);
    if (!ok) _mostrarErro();
  }

  void _mostrarErro() {
    final mensagem = context.read<AppState>().erro ?? 'Não foi possível concluir a ação.';
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(mensagem)));
  }

  void _irParaManualComTitulo() {
    _tituloController.text = _tituloBuscaController.text.trim();
    setState(() => _isCustomTab = true);
  }

  Future<void> _submitManual() async {
    if (_formKey.currentState?.validate() != true) return;
    setState(() => _adicionando = true);
    final ok = await widget.onAdicionarManual(
      tipo: _tipoManual,
      titulo: _tituloController.text.trim(),
      tituloOriginal: _tituloOriginalController.text.trim(),
      sinopse: _sinopseController.text.trim(),
      capaUrl: _capaController.text.trim(),
      ano: int.tryParse(_anoController.text.trim()),
      duracaoMinutos: int.tryParse(_duracaoController.text.trim()),
    );
    if (!mounted) return;
    setState(() => _adicionando = false);
    if (ok) {
      Navigator.of(context).pop();
    } else {
      _mostrarErro();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = widget.colors;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: DraggableScrollableSheet(
        initialChildSize: 0.85,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) {
          return Container(
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              children: [
                const SizedBox(height: 12),
                Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(color: colors.borderStrong, borderRadius: BorderRadius.circular(4)),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Adicionar Título',
                          style: AppText.display(color: colors.textPrimary, fontSize: 18, fontWeight: FontWeight.w800)),
                      IconButton(
                        icon: Icon(Icons.close, color: colors.textSecondary),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(color: colors.background, borderRadius: BorderRadius.circular(14)),
                    child: Row(
                      children: [
                        Expanded(child: _modeButton('Buscar', Icons.search, !_isCustomTab, () => setState(() => _isCustomTab = false))),
                        Expanded(child: _modeButton('Personalizado', Icons.edit_outlined, _isCustomTab, () => setState(() => _isCustomTab = true))),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: _isCustomTab ? _buildCustomForm(scrollController) : _buildBusca(scrollController),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _modeButton(String label, IconData icon, bool isActive, VoidCallback onTap) {
    final colors = widget.colors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isActive ? colors.accent : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: isActive ? Colors.white : colors.textSecondary),
            const SizedBox(width: 6),
            Text(label,
                style: AppText.body(
                    color: isActive ? Colors.white : colors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }

  Widget _tipoChip(String label, TipoMidia tipo, TipoMidia selecionado, ValueChanged<TipoMidia> onSelect) {
    final colors = widget.colors;
    final isSelected = tipo == selecionado;
    return Expanded(
      child: InkWell(
        onTap: () => onSelect(tipo),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? colors.accent : colors.background,
            border: Border.all(color: isSelected ? colors.accent : colors.borderStrong),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(label,
              style: AppText.body(color: isSelected ? Colors.white : colors.textSecondary, fontSize: 12, fontWeight: FontWeight.w700)),
        ),
      ),
    );
  }

  Widget _buildBusca(ScrollController scrollController) {
    final colors = widget.colors;
    final midiasNaLista = context.watch<AppState>().midias;
    return ListView(
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      children: [
        Row(
          children: [
            // "Filme" e "Série" buscam exatamente a mesma fonte (TMDB/OMDb) e
            // devolvem os dois tipos já misturados e identificados - por isso
            // uma aba só; "Anime" é uma fonte de verdade diferente (AniList).
            _tipoChip('Filme/Série', TipoMidia.filme, _tipoBusca, (t) => setState(() => _tipoBusca = t)),
            const SizedBox(width: 8),
            _tipoChip('Anime', TipoMidia.anime, _tipoBusca, (t) => setState(() => _tipoBusca = t)),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: colors.background,
                  border: Border.all(color: colors.borderStrong),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: TextField(
                  controller: _tituloBuscaController,
                  onSubmitted: (_) => _buscar(),
                  style: AppText.body(color: colors.textPrimary, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'Nome do título...',
                    hintStyle: AppText.body(color: colors.textMuted, fontSize: 13),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: _buscando ? null : _buscar,
                style: ElevatedButton.styleFrom(backgroundColor: colors.accent, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                child: _buscando
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.search, color: Colors.white),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (_resultados == null && !_buscando)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text('Busque por título pra ver os resultados.',
                textAlign: TextAlign.center, style: AppText.body(color: colors.textMuted, fontSize: 12.5)),
          ),
        if (_resultados != null && _resultados!.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: colors.background, border: Border.all(color: colors.border), borderRadius: BorderRadius.circular(14)),
            child: Column(
              children: [
                Text('Nenhum resultado encontrado.', style: AppText.body(color: colors.textSecondary, fontSize: 13)),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: _irParaManualComTitulo,
                  style: OutlinedButton.styleFrom(side: BorderSide(color: colors.accent)),
                  child: Text('Cadastrar manualmente', style: AppText.body(color: colors.accent, fontSize: 12.5, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),
        if (_resultados != null)
          ..._resultados!.map((r) {
            Midia? existente;
            for (final m in midiasNaLista) {
              if (m.origem == r.origem && m.idExterno == r.idExterno) {
                existente = m;
                break;
              }
            }
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: colors.background,
                border: Border.all(color: colors.border),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: SizedBox(width: 44, height: 56, child: NetworkPoster(url: r.capaUrl, colors: colors)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(r.titulo, style: AppText.body(color: colors.textPrimary, fontSize: 13, fontWeight: FontWeight.w700)),
                        Text(r.ano != null ? '${tipoMidiaLabel(r.tipo)} • ${r.ano}' : tipoMidiaLabel(r.tipo),
                            style: AppText.body(color: colors.textMuted, fontSize: 11)),
                      ],
                    ),
                  ),
                  InkWell(
                    onTap: _adicionando
                        ? null
                        : existente != null
                            ? () => _confirmarRemoverResultado(existente!)
                            : () => _escolherResultado(r),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(color: existente != null ? Colors.green : colors.accent, shape: BoxShape.circle),
                      child: Icon(existente != null ? Icons.check : Icons.add, color: Colors.white, size: 18),
                    ),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _buildCustomForm(ScrollController scrollController) {
    final colors = widget.colors;
    return Form(
      key: _formKey,
      child: ListView(
        controller: scrollController,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          _fieldLabel('Tipo'),
          Row(
            children: [
              _tipoChip('Filme', TipoMidia.filme, _tipoManual, (t) => setState(() => _tipoManual = t)),
              const SizedBox(width: 8),
              _tipoChip('Série', TipoMidia.serie, _tipoManual, (t) => setState(() => _tipoManual = t)),
              const SizedBox(width: 8),
              _tipoChip('Anime', TipoMidia.anime, _tipoManual, (t) => setState(() => _tipoManual = t)),
            ],
          ),
          const SizedBox(height: 14),
          _fieldLabel('Título *'),
          _textField(_tituloController, 'Ex: Titanic', validator: (v) => (v == null || v.trim().isEmpty) ? 'Campo obrigatório' : null),
          const SizedBox(height: 14),
          _fieldLabel('Título original (opcional)'),
          _textField(_tituloOriginalController, 'Ex: Titanic (1997)'),
          const SizedBox(height: 14),
          _fieldLabel('Sinopse (opcional)'),
          _textField(_sinopseController, 'Do que se trata?', maxLines: 3),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _fieldLabel('Ano (opcional)'),
                    _textField(_anoController, '2024', keyboardType: TextInputType.number),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _fieldLabel('Duração em min. (opcional)'),
                    _textField(_duracaoController, '120', keyboardType: TextInputType.number),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _fieldLabel('Link da capa (opcional)'),
          _textField(_capaController, 'https://exemplo.com/capa.jpg', keyboardType: TextInputType.url),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: colors.accent,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
              onPressed: _adicionando ? null : _submitManual,
              child: Text(_adicionando ? 'SALVANDO...' : 'SALVAR',
                  style: AppText.body(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w800, letterSpacing: 1)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _fieldLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(text, style: AppText.body(color: widget.colors.textSecondary, fontSize: 11.5, fontWeight: FontWeight.w700)),
    );
  }

  Widget _textField(TextEditingController controller, String hint,
      {TextInputType? keyboardType, int maxLines = 1, String? Function(String?)? validator}) {
    final colors = widget.colors;
    return Container(
      decoration: BoxDecoration(
        color: colors.background,
        border: Border.all(color: colors.borderStrong),
        borderRadius: BorderRadius.circular(12),
      ),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        maxLines: maxLines,
        validator: validator,
        style: AppText.body(color: colors.textPrimary, fontSize: 13),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: AppText.body(color: colors.textMuted, fontSize: 12),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        ),
      ),
    );
  }
}
