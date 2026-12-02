import 'package:material_ui/material_ui.dart';
import 'package:spendsense/backend/spendsense_backend.dart';

import '../controllers/spendsense_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/animated_rolling_number.dart';
import '../widgets/common_widgets.dart';
import '../widgets/frosted_glass.dart';

enum _LedgerFilter { all, outflow, inflow, needsReview }

/// Emerald Glass full searchable & filterable encrypted Transaction Ledger screen.
class LedgerScreen extends StatefulWidget {
  const LedgerScreen({
    super.key,
    required this.controller,
    required this.onOpenStudio,
    required this.onInspectTransaction,
    required this.onLogTransaction,
    required this.onOpenSmsTools,
  });

  final SpendSenseController controller;
  final VoidCallback onOpenStudio;
  final ValueChanged<TransactionModel> onInspectTransaction;
  final VoidCallback onLogTransaction;
  final VoidCallback onOpenSmsTools;

  @override
  State<LedgerScreen> createState() => _LedgerScreenState();
}

class _LedgerScreenState extends State<LedgerScreen> {
  final _searchCtrl = TextEditingController();
  _LedgerFilter _filter = _LedgerFilter.all;
  ExpenseCategory? _selectedCategory;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<TransactionModel> _filteredTransactions() {
    final q = _searchCtrl.text.trim().toLowerCase();
    return widget.controller.transactions.where((tx) {
      final matchesFilter = switch (_filter) {
        _LedgerFilter.all => true,
        _LedgerFilter.outflow => tx.type == TransactionType.outflow,
        _LedgerFilter.inflow => tx.type == TransactionType.inflow,
        _LedgerFilter.needsReview => tx.needsReview,
      };
      if (!matchesFilter) return false;
      if (_selectedCategory != null && tx.category != _selectedCategory) {
        return false;
      }
      if (q.isEmpty) return true;
      return tx.merchant.toLowerCase().contains(q) ||
          (tx.note?.toLowerCase().contains(q) ?? false) ||
          (tx.referenceId?.toLowerCase().contains(q) ?? false) ||
          tx.category.displayName.toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = SpendSenseTokens.of(context);
    final c = widget.controller;
    final items = _filteredTransactions();
    final reviewCount = c.transactions.where((t) => t.needsReview).length;
    final dash = c.dashboard;
    final replayKey = 'ledger_${c.tabVisitCount}';

    return RefreshIndicator(
      onRefresh: () => c.refreshAll(),
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: EmeraldBokehBackground(
              child: SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
                      child: Row(
                        children: [
                          const Text(
                            'Ledger',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(width: 8),
                          TactileScale(
                            onTap: widget.onLogTransaction,
                            child: FrostedGlassContainer(
                              borderRadius: 16,
                              blurSigma: 12,
                              fillAlphaStart: 0.25,
                              fillAlphaEnd: 0.10,
                              borderAlpha: 0.30,
                              padding: const EdgeInsets.all(6),
                              child: const Icon(
                                Icons.add_rounded,
                                color: Colors.white,
                                size: 17,
                              ),
                            ),
                          ),
                          const Spacer(),
                          StyleStudioPill(
                            controller: c,
                            onOpenStudio: widget.onOpenStudio,
                            onDarkHero: true,
                          ),
                        ],
                      ),
                    ),

                    // Frosted Inflow / Outflow Summary Row with Rolling Numbers
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
                      child: Row(
                        children: [
                          Expanded(
                            child: FrostedGlassContainer(
                              borderRadius: 20,
                              blurSigma: 16,
                              fillAlphaStart: 0.22,
                              fillAlphaEnd: 0.08,
                              borderAlpha: 0.30,
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Period Inflow',
                                    style: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.78),
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  AnimatedRollingNumber(
                                    value: dash?.periodInflow ?? 0.0,
                                    hidden: c.balanceHidden,
                                    replayKey: '${replayKey}_in',
                                    style: const TextStyle(
                                      color: Color(0xFFA7F3D0),
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FrostedGlassContainer(
                              borderRadius: 20,
                              blurSigma: 16,
                              fillAlphaStart: 0.22,
                              fillAlphaEnd: 0.08,
                              borderAlpha: 0.30,
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Period Outflow',
                                        style: TextStyle(
                                          color: Colors.white
                                              .withValues(alpha: 0.78),
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      TactileScale(
                                        onTap: c.toggleBalanceHidden,
                                        child: Icon(
                                          c.balanceHidden
                                              ? Icons.visibility_off_rounded
                                              : Icons.visibility_rounded,
                                          size: 15,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  AnimatedRollingNumber(
                                    value: dash?.periodOutflow ?? 0.0,
                                    hidden: c.balanceHidden,
                                    replayKey: '${replayKey}_out',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Rounded lower sheet search bar transition
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
                      decoration: BoxDecoration(
                        color: tokens.canvas,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(30),
                        ),
                      ),
                      child: TextField(
                        controller: _searchCtrl,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: 'Search merchant, ref no., or note...',
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: _searchCtrl.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.close_rounded),
                                  onPressed: () {
                                    _searchCtrl.clear();
                                    setState(() {});
                                  },
                                )
                              : null,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 120),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // Filter Pills
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ChoiceChip(
                        label: const Text('All'),
                        selected: _filter == _LedgerFilter.all,
                        onSelected: (_) =>
                            setState(() => _filter = _LedgerFilter.all),
                      ),
                      const SizedBox(width: 6),
                      ChoiceChip(
                        label: const Text('Expenses'),
                        selected: _filter == _LedgerFilter.outflow,
                        onSelected: (_) =>
                            setState(() => _filter = _LedgerFilter.outflow),
                      ),
                      const SizedBox(width: 6),
                      ChoiceChip(
                        label: const Text('Inflows'),
                        selected: _filter == _LedgerFilter.inflow,
                        onSelected: (_) =>
                            setState(() => _filter = _LedgerFilter.inflow),
                      ),
                      const SizedBox(width: 6),
                      ChoiceChip(
                        label: Text(
                          reviewCount > 0 ? 'Review ($reviewCount)' : 'Review',
                        ),
                        selected: _filter == _LedgerFilter.needsReview,
                        onSelected: (_) =>
                            setState(() => _filter = _LedgerFilter.needsReview),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),

                // Optional Category Filter Strip
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      FilterChip(
                        label: const Text('Any Category'),
                        selected: _selectedCategory == null,
                        onSelected: (_) =>
                            setState(() => _selectedCategory = null),
                      ),
                      const SizedBox(width: 6),
                      for (final cat in ExpenseCategory.values) ...[
                        FilterChip(
                          label: Text(cat.displayName.split(' ').first),
                          selected: _selectedCategory == cat,
                          onSelected: (_) => setState(() {
                            _selectedCategory =
                                _selectedCategory == cat ? null : cat;
                          }),
                        ),
                        const SizedBox(width: 6),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                if (c.transactions.isEmpty)
                  EmptyStatePreviewCard(
                    controller: c,
                    onOpenSmsTools: widget.onOpenSmsTools,
                  )
                else if (items.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: tokens.surface,
                      borderRadius: BorderRadius.circular(tokens.cardRadius),
                      border: Border.all(color: tokens.border),
                    ),
                    child: Text(
                      'No transactions match your current filter.',
                      style: TextStyle(color: tokens.textSecondary),
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.surface,
                      borderRadius: BorderRadius.circular(tokens.cardRadius),
                      border: Border.all(color: tokens.border),
                    ),
                    child: Column(
                      children: [
                        for (var i = 0; i < items.length; i++)
                          StaggeredFadeSlide(
                            index: i,
                            child: SpendSenseTransactionTile(
                              transaction: items[i],
                              walletName: c.wallets
                                  .where((w) => w.id == items[i].walletId)
                                  .map((w) => w.name)
                                  .firstOrNull,
                              onTap: () => widget.onInspectTransaction(items[i]),
                            ),
                          ),
                      ],
                    ),
                  ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}
