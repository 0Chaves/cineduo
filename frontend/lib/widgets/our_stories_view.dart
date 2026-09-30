import 'package:flutter/material.dart';

import '../models/midia.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'common.dart';

const _nomesMeses = [
  'Janeiro', 'Fevereiro', 'Março', 'Abril', 'Maio', 'Junho',
  'Julho', 'Agosto', 'Setembro', 'Outubro', 'Novembro', 'Dezembro',
];

/// Altura fixa de um dia na régua. Todo dia ocupa isso, tenha acontecido algo
/// ou não - é o que faz a distância na tela corresponder à distância no tempo:
/// um mês vazio de 30 dias mede 30x isso, e dez dias parados medem o dobro de
/// cinco. Um dia só passa dessa altura quando o que foi assistido nele não
/// cabe, já que o card é mais alto que a fatia de um dia.
const double _alturaDia = 26;

/// Folga fixa depois de cada dia com sessão. Sem ela, dois dias seguidos
/// (nenhum dia vazio entre eles) ficariam colados como se fossem o mesmo dia -
/// e só o que foi assistido no MESMO dia deve ficar colado.
const double _folgaEntreDias = 16;

/// Geometria da régua à esquerda: a linha vertical e a coluna onde os cards
/// começam.
const double _xLinha = 30;
const double _xConteudo = 56;

class OurStoriesView extends StatelessWidget {
  final AppColors colors;
  final List<Midia> midias;
  final int usuarioAtualId;
  final ValueChanged<Midia> onSelectMidia;
  final VoidCallback onOpenAddMidia;

  const OurStoriesView({
    super.key,
    required this.colors,
    required this.midias,
    required this.usuarioAtualId,
    required this.onSelectMidia,
    required this.onOpenAddMidia,
  });

  @override
  Widget build(BuildContext context) {
    final assistidos = midias.where((m) => m.status == StatusMidia.assistido).toList();
    final avaliadosPorMim = midias.where((m) => m.notaDe(usuarioAtualId) != null).length;

    final entradas = <_Entrada>[];
    for (final midia in assistidos) {
      final data = DateTime.tryParse(midia.dataAssistido ?? midia.criadoEm);
      if (data != null) entradas.add(_Entrada(midia, data));
    }
    entradas.sort((a, b) => b.data.compareTo(a.data));

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: _buildCabecalho(assistidos.length, avaliadosPorMim),
          ),
        ),
        if (entradas.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 100),
              child: _buildVazio(),
            ),
          )
        else
          ..._buildLinhaDoTempo(entradas),
      ],
    );
  }

  Widget _buildCabecalho(int totalAssistidos, int avaliadosPorMim) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [colors.accent.withOpacity(0.2), colors.surface, colors.background],
            ),
            border: Border.all(color: colors.border),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.favorite, size: 16, color: colors.accent),
                  const SizedBox(width: 6),
                  Text('DIÁRIO DA DUPLA',
                      style: AppText.body(color: colors.accent, fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 1)),
                ],
              ),
              const SizedBox(height: 6),
              Text('Nossas Histórias',
                  style: AppText.display(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text('Cada sessão a dois deixa uma marca, um abraço e uma lembrança única.',
                  style: AppText.body(color: colors.textSecondary, fontSize: 12.5)),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(child: _statBox('$totalAssistidos', 'Assistidos', colors.accent)),
                  const SizedBox(width: 10),
                  Expanded(child: _statBox('$avaliadosPorMim', 'Avaliados por Mim', colors.accentSoft)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Icon(Icons.calendar_today, size: 14, color: colors.accent),
            const SizedBox(width: 8),
            Text('LINHA DO TEMPO',
                style: AppText.body(color: colors.textSecondary, fontSize: 11.5, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
          ],
        ),
      ],
    );
  }

  Widget _buildVazio() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.border),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Icon(Icons.movie_outlined, size: 44, color: colors.textMuted),
          const SizedBox(height: 10),
          Text('Nenhum título assistido ainda',
              style: AppText.display(color: colors.textPrimary, fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(
            'Marque um título como assistido para começar a registrar as opiniões e memórias de vocês!',
            textAlign: TextAlign.center,
            style: AppText.body(color: colors.textSecondary, fontSize: 12),
          ),
          const SizedBox(height: 14),
          ElevatedButton(
            onPressed: onOpenAddMidia,
            style: ElevatedButton.styleFrom(backgroundColor: colors.accent, elevation: 0),
            child: Text('Adicionar Primeiro Título',
                style: AppText.body(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  /// Percorre mês a mês do mais recente ao mais antigo, sem pular os vazios -
  /// um mês em branco na linha é justamente o que mostra o tempo parado.
  List<Widget> _buildLinhaDoTempo(List<_Entrada> entradas) {
    final porDia = <DateTime, List<Midia>>{};
    for (final entrada in entradas) {
      final dia = DateTime(entrada.data.year, entrada.data.month, entrada.data.day);
      porDia.putIfAbsent(dia, () => []).add(entrada.midia);
    }

    final maisRecente = entradas.first.data;
    final maisAntiga = entradas.last.data;
    final slivers = <Widget>[];

    final ultimoMes = DateTime(maisAntiga.year, maisAntiga.month);
    var mes = DateTime(maisRecente.year, maisRecente.month);

    while (!mes.isBefore(ultimoMes)) {
      // A régua vai da sessão mais recente até a mais antiga: nas duas pontas
      // os dias fora desse intervalo virariam um vão vazio sem significado.
      final noMesMaisRecente = mes.year == maisRecente.year && mes.month == maisRecente.month;
      final noMesMaisAntigo = mes.year == maisAntiga.year && mes.month == maisAntiga.month;

      // O grupo é o que faz um mês empurrar o anterior para fora ao chegar no
      // topo. Soltos no CustomScrollView, os headers fixos iriam se empilhando
      // e depois de alguns meses sobrariam só eles na tela.
      slivers.add(SliverMainAxisGroup(slivers: [
        SliverPersistentHeader(
          pinned: true,
          delegate: _MesHeaderDelegate(mes: mes, colors: colors),
        ),
        SliverToBoxAdapter(
          child: _buildMes(
            mes,
            noMesMaisRecente ? maisRecente.day : _ultimoDiaDoMes(mes),
            noMesMaisAntigo ? maisAntiga.day : 1,
            porDia,
          ),
        ),
      ]));

      mes = DateTime(mes.year, mes.month - 1);
    }

    slivers.add(const SliverToBoxAdapter(child: SizedBox(height: 100)));
    return slivers;
  }

  int _ultimoDiaDoMes(DateTime mes) => DateTime(mes.year, mes.month + 1, 0).day;

  /// Desce dia a dia do mais recente ao mais antigo. Dias sem nada viram só
  /// altura na linha - os consecutivos entram como um espaço só, que mede o
  /// mesmo que eles somados e evita centenas de widgets por mês vazio.
  Widget _buildMes(DateTime mes, int diaInicial, int diaFinal, Map<DateTime, List<Midia>> porDia) {
    final conteudo = <Widget>[];
    var diasVaziosSeguidos = 0;

    void fecharEspacoVazio() {
      if (diasVaziosSeguidos == 0) return;
      conteudo.add(SizedBox(height: diasVaziosSeguidos * _alturaDia));
      diasVaziosSeguidos = 0;
    }

    for (var dia = diaInicial; dia >= diaFinal; dia--) {
      final doDia = porDia[DateTime(mes.year, mes.month, dia)];
      if (doDia == null) {
        diasVaziosSeguidos++;
        continue;
      }
      fecharEspacoVazio();
      conteudo.add(Padding(padding: const EdgeInsets.only(bottom: _folgaEntreDias), child: _buildDia(doDia)));
    }
    fecharEspacoVazio();

    return Stack(
      children: [
        // A linha atravessa o mês inteiro, inclusive os vazios, ligando um
        // bloco ao outro numa linha só de ponta a ponta.
        Positioned(
          left: _xLinha,
          top: 0,
          bottom: 0,
          child: Container(width: 2, color: colors.border),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: conteudo),
      ],
    );
  }

  /// Tudo que foi assistido no mesmo dia entra num bloco só, com os cards
  /// encostados - é o que diferencia visualmente uma maratona de sessões em
  /// dias separados.
  Widget _buildDia(List<Midia> doDia) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: _xConteudo,
          child: Padding(
            padding: const EdgeInsets.only(left: 25, top: 22),
            child: Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: colors.accent,
                shape: BoxShape.circle,
                border: Border.all(color: colors.background, width: 2),
              ),
            ),
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Column(
              children: [
                for (var i = 0; i < doDia.length; i++)
                  // Só as pontas do bloco são arredondadas: os cards do mesmo
                  // dia se encaixam como um pedaço único da linha, em vez de
                  // parecerem sessões separadas.
                  _buildTimelineCard(
                    doDia[i],
                    BorderRadius.vertical(
                      top: Radius.circular(i == 0 ? 20 : 0),
                      bottom: Radius.circular(i == doDia.length - 1 ? 20 : 0),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _statBox(String value, String label, Color valueColor) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: colors.background.withOpacity(0.7),
        border: Border.all(color: colors.border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(value, style: AppText.display(color: valueColor, fontSize: 17, fontWeight: FontWeight.w900)),
          const SizedBox(height: 2),
          Text(label,
              textAlign: TextAlign.center,
              style: AppText.body(color: colors.textMuted, fontSize: 9, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  Widget _buildTimelineCard(Midia midia, BorderRadius raio) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: raio,
        onTap: () => onSelectMidia(midia),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: colors.surface,
            border: Border.all(color: colors.border),
            borderRadius: raio,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(width: 76, height: 108, child: NetworkPoster(url: midia.capaUrl, colors: colors)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(midia.titulo,
                        style: AppText.display(color: colors.textPrimary, fontSize: 15, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(
                      [
                        tipoMidiaLabel(midia.tipo),
                        if (midia.ano != null) '${midia.ano}',
                        if (midia.dataAssistido != null) 'Assistido em ${_formatarData(midia.dataAssistido!)}',
                      ].join(' • '),
                      style: AppText.body(color: colors.textMuted, fontSize: 10.5),
                    ),
                    if (midia.notas.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: midia.notas
                            .map((n) => NotaBadge(nome: n.usuario.nome, nota: n.nota, colors: colors))
                            .toList(),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatarData(String isoDate) {
    final data = DateTime.tryParse(isoDate);
    if (data == null) return isoDate;
    return '${data.day.toString().padLeft(2, '0')}/${data.month.toString().padLeft(2, '0')}/${data.year}';
  }
}

class _Entrada {
  final Midia midia;
  final DateTime data;
  const _Entrada(this.midia, this.data);
}

/// Mês e ano grudados no topo enquanto a régua daquele mês passa por baixo.
/// Fundo e ano translúcidos de propósito: a linha continua visível por trás, e
/// o mês acompanha o ano para não se perder a referência ao rolar para longe
/// de onde ele foi anunciado.
class _MesHeaderDelegate extends SliverPersistentHeaderDelegate {
  final DateTime mes;
  final AppColors colors;

  const _MesHeaderDelegate({required this.mes, required this.colors});

  @override
  double get minExtent => 38;

  @override
  double get maxExtent => 38;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.only(left: 16),
      color: colors.background.withOpacity(0.72),
      child: Row(
        children: [
          Text(
            '${mes.year}',
            style: AppText.display(
              color: colors.textPrimary.withOpacity(0.55),
              fontSize: 22,
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(width: 10),
          Text(
            _nomesMeses[mes.month - 1].toUpperCase(),
            style: AppText.body(
              color: colors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _MesHeaderDelegate oldDelegate) =>
      oldDelegate.mes != mes || oldDelegate.colors != colors;
}
