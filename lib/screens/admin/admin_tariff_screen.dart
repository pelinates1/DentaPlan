import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';
import '../../widgets/auth_alert_banner.dart';
import '../../widgets/denta_app_bar.dart';
import '../../widgets/status_badge.dart';

/// Admin Right Tab — Resmi Ücret Tarifesi Yönetimi (Dropdown Kategori + Güncelle + Ekle + Sil)
class AdminTariffScreen extends ConsumerStatefulWidget {
  const AdminTariffScreen({super.key});

  @override
  ConsumerState<AdminTariffScreen> createState() => _AdminTariffScreenState();
}

class _AdminTariffScreenState extends ConsumerState<AdminTariffScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _selectedCategoryId = 'all';
  String? _busyId;
  String? _alertMessage;
  bool _alertIsSuccess = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _openEditPriceDialog(DentalProcedure proc) async {
    final result = await showDialog<String>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.72),
      builder: (_) => _EditProcedurePriceDialog(proc: proc),
    );
    if (result != null && mounted) {
      ref.invalidate(proceduresProvider);
      ref.invalidate(weeklyAuditLogsProvider);
      setState(() {
        _alertMessage = result;
        _alertIsSuccess = true;
      });
    }
  }

  Future<void> _openAddProcedureDialog() async {
    final categories = await ref.read(categoriesProvider.future);
    if (!mounted || categories.isEmpty) return;

    final result = await showDialog<String>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.72),
      builder: (_) => _AddProcedureDialog(categories: categories),
    );
    if (result != null && mounted) {
      ref.invalidate(proceduresProvider);
      ref.invalidate(weeklyAuditLogsProvider);
      setState(() {
        _alertMessage = result;
        _alertIsSuccess = true;
      });
    }
  }

  Future<void> _confirmDeleteProcedure(DentalProcedure proc) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ok = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.7),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.midnightNavy : Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: isDark
                    ? AppTheme.skyLight.withValues(alpha: 0.28)
                    : const Color(0xFFCBD5E1),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'İşlemi Tarifeden Sil',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : AppTheme.midnightNavy,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  '${proc.code} — ${proc.name} işlemini resmi ücret tarifesinden kaldırmak istediğinize emin misiniz?',
                  style: TextStyle(
                    fontSize: 13.5,
                    color: isDark
                        ? const Color(0xFFCBD5E1)
                        : const Color(0xFF475569),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(ctx).pop(false),
                        child: const Text('Vazgeç'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(ctx).pop(true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFEF4444),
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(46),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Sil',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (ok != true) return;

    setState(() {
      _busyId = proc.id;
      _alertMessage = null;
    });
    try {
      await ref
          .read(adminRepositoryProvider)
          .deleteProcedure(procedureId: proc.id);
      ref.invalidate(proceduresProvider);
      ref.invalidate(weeklyAuditLogsProvider);
      if (!mounted) return;
      setState(() {
        _alertMessage = '${proc.name} tarifeden kaldırıldı.';
        _alertIsSuccess = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _alertMessage = e.toString();
        _alertIsSuccess = false;
      });
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final proceduresAsync = ref.watch(proceduresProvider);
    final categoriesAsync = ref.watch(categoriesProvider);

    final allProcs = proceduresAsync.valueOrNull ?? const <DentalProcedure>[];
    final categories =
        categoriesAsync.valueOrNull ?? const <TreatmentCategory>[];

    final query = _searchCtrl.text.trim().toLowerCase();
    final shown = allProcs.where((p) {
      if (_selectedCategoryId != 'all' && p.categoryId != _selectedCategoryId) {
        return false;
      }
      if (query.isEmpty) return true;
      return p.name.toLowerCase().contains(query) ||
          p.code.toLowerCase().contains(query) ||
          p.categoryName.toLowerCase().contains(query);
    }).toList();

    final isWide = MediaQuery.sizeOf(context).width >= 820;
    final hPad = isWide ? 28.0 : 16.0;

    Widget categoryDropdown() {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.surfaceSlate : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isDark
                ? AppTheme.skyLight.withValues(alpha: 0.24)
                : const Color(0xFFCBD5E1),
          ),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: _selectedCategoryId,
            isExpanded: true,
            dropdownColor: isDark ? AppTheme.midnightNavy : Colors.white,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
            items: [
              const DropdownMenuItem<String>(
                value: 'all',
                child: Text('Tüm Kategoriler'),
              ),
              ...categories.map(
                (c) => DropdownMenuItem<String>(
                  value: c.id,
                  child: Text(c.name, overflow: TextOverflow.ellipsis),
                ),
              ),
            ],
            onChanged: (v) {
              if (v != null) setState(() => _selectedCategoryId = v);
            },
          ),
        ),
      );
    }

    Widget searchBox() {
      return TextField(
        controller: _searchCtrl,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          hintText: 'İşlem adı veya kodu ara (ör. Dolgu, D-101)...',
          prefixIcon: const Icon(Icons.search_rounded, size: 20),
          suffixIcon: _searchCtrl.text.isNotEmpty
              ? IconButton(
                  tooltip: 'Temizle',
                  onPressed: () {
                    _searchCtrl.clear();
                    setState(() {});
                  },
                  icon: const Icon(Icons.close_rounded, size: 18),
                )
              : null,
        ),
      );
    }

    return Scaffold(
      appBar: const DentaAppBar(automaticallyImplyLeading: false),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(proceduresProvider);
          ref.invalidate(categoriesProvider);
        },
        child: ListView(
          padding: EdgeInsets.fromLTRB(hPad, 20, hPad, 30),
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 10,
              children: [
                Text(
                  'Ücret Tarifesi',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                FilledButton.icon(
                  onPressed: _openAddProcedureDialog,
                  icon: const Icon(Icons.add_rounded, size: 19),
                  label: const Text('Yeni İşlem Ekle'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(158, 42),
                    textStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Downward-Opening Category Dropdown + Search
            if (isWide)
              Row(
                children: [
                  SizedBox(width: 245, child: categoryDropdown()),
                  const SizedBox(width: 12),
                  Expanded(child: searchBox()),
                ],
              )
            else ...[
              categoryDropdown(),
              const SizedBox(height: 10),
              searchBox(),
            ],

            if (_alertMessage != null) ...[
              const SizedBox(height: 14),
              AuthAlertBanner(
                message: _alertMessage!,
                isSuccess: _alertIsSuccess,
                onDismissed: () => setState(() => _alertMessage = null),
              ),
            ],
            if (proceduresAsync.hasError && allProcs.isEmpty) ...[
              const SizedBox(height: 14),
              AuthAlertBanner(
                message: 'Tarife yüklenemedi: ${proceduresAsync.error}',
              ),
            ],
            const SizedBox(height: 16),

            if (proceduresAsync.isLoading && allProcs.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 56),
                child: Center(
                  child: CircularProgressIndicator(color: AppTheme.skyAccent),
                ),
              )
            else if (shown.isEmpty)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.surfaceSlate : Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: isDark
                        ? AppTheme.skyLight.withValues(alpha: 0.2)
                        : const Color(0xFFCBD5E1),
                  ),
                ),
                child: const Center(
                  child: Text(
                    'Eşleşen tarife işlemi bulunamadı.',
                    style: TextStyle(color: AppTheme.mutedSlate),
                  ),
                ),
              )
            else
              ...shown.map((p) {
                final isBusy = _busyId == p.id;
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isDark ? AppTheme.surfaceSlate : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isDark
                          ? AppTheme.skyLight.withValues(alpha: 0.22)
                          : const Color(0xFFCBD5E1),
                    ),
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 10,
                    children: [
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: isWide ? 520 : 300,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 8,
                              runSpacing: 4,
                              children: [
                                StatusBadge(
                                  label: p.code,
                                  color: AppTheme.skyAccent,
                                ),
                                Text(
                                  p.name,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${p.categoryName.isNotEmpty ? '${p.categoryName} · ' : ''}Tahmini ${p.estimatedMinutes} dk',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.mutedSlate,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (isBusy)
                        const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppTheme.skyAccent,
                          ),
                        )
                      else
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.iceBlue.withValues(
                                  alpha: isDark ? 0.16 : 0.1,
                                ),
                                borderRadius: BorderRadius.circular(11),
                                border: Border.all(
                                  color:
                                      AppTheme.skyAccent.withValues(alpha: 0.4),
                                ),
                              ),
                              child: Text(
                                AppFormatters.currency(p.defaultPrice),
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: isDark
                                      ? AppTheme.skyLight
                                      : const Color(0xFF0369A1),
                                ),
                              ),
                            ),
                            InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () => _openEditPriceDialog(p),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: AppTheme.skyAccent
                                        .withValues(alpha: 0.45),
                                  ),
                                ),
                                child: Text(
                                  '✎ Güncelle',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: isDark
                                        ? AppTheme.skyLight
                                        : const Color(0xFF0284C7),
                                  ),
                                ),
                              ),
                            ),
                            InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () => _confirmDeleteProcedure(p),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEF4444)
                                      .withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: const Color(0xFFEF4444)
                                        .withValues(alpha: 0.45),
                                  ),
                                ),
                                child: const Text(
                                  'Sil',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFFF87171),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}

class _EditProcedurePriceDialog extends ConsumerStatefulWidget {
  const _EditProcedurePriceDialog({required this.proc});

  final DentalProcedure proc;

  @override
  ConsumerState<_EditProcedurePriceDialog> createState() =>
      _EditProcedurePriceDialogState();
}

class _EditProcedurePriceDialogState
    extends ConsumerState<_EditProcedurePriceDialog> {
  late final TextEditingController _priceCtrl = TextEditingController(
    text: widget.proc.defaultPrice.toStringAsFixed(0),
  );
  bool _saving = false;
  String? _dialogErr;

  @override
  void dispose() {
    _priceCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Dialog(
      backgroundColor: isDark ? AppTheme.surfaceSlate : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(
          color: AppTheme.skyAccent.withValues(alpha: 0.42),
        ),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${widget.proc.code} — ${widget.proc.name}',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Güncellenen resmi tarife ücreti, diş hekimlerinin oluşturacağı yeni tedavi planlarına otomatik olarak yansır.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
              if (_dialogErr != null) ...[
                const SizedBox(height: 10),
                AuthAlertBanner(
                  message: _dialogErr!,
                  onDismissed: () => setState(() => _dialogErr = null),
                ),
              ],
              const SizedBox(height: 14),
              TextField(
                controller: _priceCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Yeni Resmi Ücret (₺)',
                ),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed:
                        _saving ? null : () => Navigator.of(context).pop(),
                    child: const Text('Vazgeç'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _saving
                        ? null
                        : () async {
                            final parsed = double.tryParse(
                              _priceCtrl.text.trim().replaceAll(',', '.'),
                            );
                            if (parsed == null || parsed < 0) {
                              setState(() {
                                _dialogErr =
                                    'Lütfen geçerli bir ücret tutarı girin.';
                              });
                              return;
                            }
                            setState(() {
                              _saving = true;
                              _dialogErr = null;
                            });
                            try {
                              await ref
                                  .read(adminRepositoryProvider)
                                  .updateProcedurePrice(
                                    procedureId: widget.proc.id,
                                    newPrice: parsed,
                                  );
                              if (!context.mounted) return;
                              Navigator.of(context).pop(
                                '${widget.proc.name} ücreti ${AppFormatters.currency(parsed)} olarak güncellendi.',
                              );
                            } catch (e) {
                              if (!mounted) return;
                              setState(() {
                                _saving = false;
                                _dialogErr = e.toString();
                              });
                            }
                          },
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(140, 42),
                    ),
                    child: _saving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppTheme.deepInk,
                            ),
                          )
                        : const Text('Ücreti Kaydet'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddProcedureDialog extends ConsumerStatefulWidget {
  const _AddProcedureDialog({required this.categories});

  final List<TreatmentCategory> categories;

  @override
  ConsumerState<_AddProcedureDialog> createState() =>
      _AddProcedureDialogState();
}

class _AddProcedureDialogState extends ConsumerState<_AddProcedureDialog> {
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _priceCtrl = TextEditingController();
  final TextEditingController _minsCtrl = TextEditingController(text: '30');
  late String _selectedCat = widget.categories.first.id;
  bool _saving = false;
  String? _dialogErr;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _priceCtrl.dispose();
    _minsCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Dialog(
      backgroundColor: isDark ? AppTheme.surfaceSlate : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(
          color: AppTheme.skyAccent.withValues(alpha: 0.42),
        ),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 430),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Yeni Tarife İşlemi Ekle',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (_dialogErr != null) ...[
                const SizedBox(height: 10),
                AuthAlertBanner(
                  message: _dialogErr!,
                  onDismissed: () => setState(() => _dialogErr = null),
                ),
              ],
              const SizedBox(height: 14),
              TextField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'İşlem Adı',
                  hintText: 'Örn. Gece Plağı (Bruksizm)',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _selectedCat,
                dropdownColor: isDark ? AppTheme.midnightNavy : Colors.white,
                decoration: const InputDecoration(labelText: 'Kategori'),
                items: widget.categories
                    .map(
                      (c) => DropdownMenuItem<String>(
                        value: c.id,
                        child: Text(c.name),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _selectedCat = v);
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _priceCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Resmi Ücret (₺)',
                        hintText: '2500',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 1,
                    child: TextField(
                      controller: _minsCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Süre (dk)',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed:
                        _saving ? null : () => Navigator.of(context).pop(),
                    child: const Text('Vazgeç'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _saving
                        ? null
                        : () async {
                            final name = _nameCtrl.text.trim();
                            final parsed = double.tryParse(
                              _priceCtrl.text.trim().replaceAll(',', '.'),
                            );
                            if (name.isEmpty) {
                              setState(
                                () => _dialogErr = 'Lütfen işlem adı girin.',
                              );
                              return;
                            }
                            if (parsed == null || parsed < 0) {
                              setState(
                                () => _dialogErr =
                                    'Lütfen geçerli bir ücret girin.',
                              );
                              return;
                            }
                            setState(() {
                              _saving = true;
                              _dialogErr = null;
                            });
                            try {
                              await ref
                                  .read(adminRepositoryProvider)
                                  .createProcedure(
                                    categoryId: _selectedCat,
                                    name: name,
                                    price: parsed,
                                    estimatedMinutes:
                                        int.tryParse(_minsCtrl.text.trim()) ??
                                            30,
                                  );
                              if (!context.mounted) return;
                              Navigator.of(context).pop(
                                '$name (${AppFormatters.currency(parsed)}) resmi tarifeye eklendi.',
                              );
                            } catch (e) {
                              if (!mounted) return;
                              setState(() {
                                _saving = false;
                                _dialogErr = e.toString();
                              });
                            }
                          },
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(135, 42),
                    ),
                    child: _saving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppTheme.deepInk,
                            ),
                          )
                        : const Text('İşlemi Ekle'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
