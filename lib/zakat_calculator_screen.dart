import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_theme.dart';
import 'app_widgets.dart';
import 'metal_rate_service.dart';
import 'zakat_calculation_service.dart';
import 'zakat_calculator.dart';

class ZakatCalculatorScreen extends StatefulWidget {
  const ZakatCalculatorScreen({super.key});

  @override
  State<ZakatCalculatorScreen> createState() => _ZakatCalculatorScreenState();
}

class _ZakatCalculatorScreenState extends State<ZakatCalculatorScreen> {
  static const _calculationService = ZakatCalculationService();
  static const _metalRateService = MetalRateService();

  final _nisabFormKey = GlobalKey<FormState>();
  final _assetsFormKey = GlobalKey<FormState>();
  final _nisabController = TextEditingController();
  final _sourceController = TextEditingController();
  final _cashController = TextEditingController();
  final _bankController = TextEditingController();
  final _otherAssetsController = TextEditingController();
  final _liabilitiesController = TextEditingController();
  final _zakatRateController = TextEditingController();

  int _step = 0;
  bool _silverBased = true;
  bool _oneHijriYear = false;
  DateTime? _valuationDate;
  String? _message;
  ZakatCalculationResult? _calculationResult;

  // Auto gold/silver rate state. The nisab field is auto-filled from
  // today's rate; _autoNisabText remembers what the app filled in so
  // a manual edit by the user is never overwritten in the background.
  MetalRates? _rates;
  bool _ratesLoading = false;
  String? _ratesError;
  String? _autoNisabText;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadRates());
  }

  Future<void> _loadRates({bool force = false}) async {
    setState(() {
      _ratesLoading = true;
      _ratesError = null;
    });
    if (_rates == null) {
      final cached = await _metalRateService.loadCachedRates();
      if (!mounted) return;
      if (cached != null) {
        _applyRates(cached, force: force);
      }
    }
    try {
      final rates = await _metalRateService.fetchRates();
      if (!mounted) return;
      _applyRates(rates, force: force);
      await _metalRateService.saveRates(rates);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _ratesError = _rates == null
            ? 'Rate load nahi hua — internet check karein, ya nisab khud likh dein.'
            : 'Fresh rate nahi mila — last saved rate use ho raha hai.';
      });
    } finally {
      if (mounted) {
        setState(() => _ratesLoading = false);
      }
    }
  }

  void _applyRates(MetalRates rates, {bool force = false}) {
    final nisabText = rates
        .nisab(silverBased: _silverBased)
        .round()
        .toString();
    final userEditedNisab =
        _nisabController.text.isNotEmpty &&
        _nisabController.text != _autoNisabText;
    setState(() {
      _rates = rates;
      if (force || !userEditedNisab) {
        _nisabController.text = nisabText;
        _autoNisabText = nisabText;
      }
      if (_zakatRateController.text.isEmpty) {
        _zakatRateController.text = '2.5';
      }
      if (_sourceController.text.isEmpty ||
          _sourceController.text.startsWith('Rate: SarafaRate') ||
          _sourceController.text.startsWith('International spot')) {
        _sourceController.text = rates.source;
      }
      if (_valuationDate == null) {
        final today = DateTime.now();
        final rateDay = DateTime(
          rates.rateDate.year,
          rates.rateDate.month,
          rates.rateDate.day,
        );
        _valuationDate = rateDay.isAfter(today)
            ? DateTime(today.year, today.month, today.day)
            : rateDay;
      }
    });
  }

  @override
  void dispose() {
    _nisabController.dispose();
    _sourceController.dispose();
    _cashController.dispose();
    _bankController.dispose();
    _otherAssetsController.dispose();
    _liabilitiesController.dispose();
    _zakatRateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Phone back button: go to the previous step instead of closing
    // the app. Only on the first step does back exit the app.
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _step > 0) {
          setState(() => _step -= 1);
        }
      },
      child: Scaffold(
      appBar: AppBar(
        toolbarHeight: 44,
        actions: [
          IconButton(
            key: const Key('resetButton'),
            tooltip: 'Reset',
            onPressed: _reset,
            icon: const Icon(Icons.restart_alt_rounded),
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFE7F0E9), AppColors.ivory],
          ),
        ),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.emeraldBright, AppColors.emerald],
                ),
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(30),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Color(0x550B3532),
                    offset: Offset(0, 10),
                    blurRadius: 20,
                  ),
                ],
              ),
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
              child: AppHeader(
                step: _step + 1,
                subtitle: _step == 0
                    ? 'Step 1 of 3'
                    : _step == 1
                    ? 'Step 2 of 3'
                    : 'Step 3 of 3',
              ),
            ),
            if (_message != null)
              MaterialBanner(
                content: Text(_message!),
                leading: const Icon(Icons.info_outline),
                actions: [
                  TextButton(
                    onPressed: () => setState(() => _message = null),
                    child: const Text('OK'),
                  ),
                ],
              ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppSpace.maxWidth,
                  ),
                  child: IndexedStack(
                    index: _step,
                    children: [
                      _buildNisabStep(),
                      _buildAssetsStep(),
                      _buildReviewStep(),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  // ---------------------------------------------------------------- Nisab
  Widget _buildNisabStep() {
    return Form(
      key: _nisabFormKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
        children: [
          const StepTitle(
            icon: AppIcons.nisab,
            title: 'Nisab',
            description: 'Auto rate — bas check karein',
          ),
          const SizedBox(height: 18),
          _buildAutoRateCard(),
          const SizedBox(height: 16),
          _buildStandardSelector(),
          const SizedBox(height: 16),
          _amountField(
            key: const Key('nisabField'),
            controller: _nisabController,
            label: 'Nisab amount',
            icon: AppIcons.nisab,
            suffix: 'PKR',
            required: true,
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _amountField(
                  key: const Key('zakatRateField'),
                  controller: _zakatRateController,
                  label: 'Zakat rate',
                  icon: Icons.percent_rounded,
                  suffix: '%',
                  required: true,
                  maxValue: 100,
                  requiredMessage: 'Enter the Zakat rate percentage.',
                ),
              ),
              const SizedBox(width: 14),
              Expanded(child: _buildDateTile()),
            ],
          ),
          const SizedBox(height: 14),
          Soft3DCard(
            padding: EdgeInsets.zero,
            child: TextFormField(
              key: const Key('sourceField'),
              controller: _sourceController,
              maxLength: 120,
              decoration: const InputDecoration(
                labelText: 'Source',
                hintText: 'Auto',
                counterText: '',
                prefixIcon: Padding(
                  padding: EdgeInsets.all(10),
                  child: IconBadge(icon: AppIcons.source, size: 38),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          ActionRow(
            primaryLabel: 'Continue to assets',
            onPrimary: _continueToAssets,
          ),
        ],
      ),
    );
  }

  Widget _buildDateTile() {
    return Soft3DCard(
      key: const Key('valuationDateField'),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      onTap: _pickDate,
      child: Row(
        children: [
          const IconBadge(icon: AppIcons.date, size: 38),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Date',
                  style: TextStyle(
                    color: AppColors.helper,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
                Text(
                  _valuationDate == null
                      ? 'Select'
                      : _formatDate(_valuationDate!),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.helper),
        ],
      ),
    );
  }

  Widget _buildStandardSelector() {
    return Row(
      key: const Key('standardSelector'),
      children: [
        Expanded(
          child: _standardCard(
            label: 'Silver-based',
            subLabel: '612.36 g',
            icon: AppIcons.silver,
            colors: const [Color(0xFFB9CBD4), AppColors.silver],
            selected: _silverBased,
            onTap: () => _selectStandard(true),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: _standardCard(
            label: 'Gold-based',
            subLabel: '87.48 g',
            icon: AppIcons.gold,
            colors: const [AppColors.goldBright, AppColors.gold],
            selected: !_silverBased,
            onTap: () => _selectStandard(false),
          ),
        ),
      ],
    );
  }

  void _selectStandard(bool silverBased) {
    setState(() => _silverBased = silverBased);
    final rates = _rates;
    if (rates != null) {
      final nisabText = rates
          .nisab(silverBased: _silverBased)
          .round()
          .toString();
      _nisabController.text = nisabText;
      _autoNisabText = nisabText;
    }
  }

  Widget _standardCard({
    required String label,
    required String subLabel,
    required IconData icon,
    required List<Color> colors,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final fg = selected ? Colors.white : AppColors.text;
    return Soft3DCard(
      selected: selected,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      child: Column(
        children: [
          IconBadge(icon: icon, colors: colors, size: 54),
          const SizedBox(height: 10),
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          Text(
            subLabel,
            style: TextStyle(
              color: selected ? Colors.white70 : AppColors.helper,
            ),
          ),
          const SizedBox(height: 6),
          Icon(
            selected
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            color: selected ? AppColors.goldBright : AppColors.border,
            size: 22,
          ),
        ],
      ),
    );
  }

  Widget _buildAutoRateCard() {
    final rates = _rates;
    return Soft3DCard(
      key: const Key('autoRateCard'),
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.cloud_done_rounded,
                color: AppColors.emeraldBright,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  "Today's rate",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
              if (_ratesLoading)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
              IconButton(
                key: const Key('refreshRateButton'),
                tooltip: "Refresh today's rate",
                onPressed: _ratesLoading
                    ? null
                    : () => _loadRates(force: true),
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
          if (rates != null) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: _rateTile(
                    label: 'Gold',
                    price: '${_formatRupees(rates.goldPerGram)}/g',
                    icon: AppIcons.gold,
                    colors: const [AppColors.goldBright, AppColors.gold],
                    tileColors: const [Color(0xFFFFF6DE), Color(0xFFF3E3B3)],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _rateTile(
                    label: 'Silver',
                    price: '${_formatRupees(rates.silverPerGram)}/g',
                    icon: AppIcons.silver,
                    colors: const [Color(0xFFB9CBD4), AppColors.silver],
                    tileColors: const [Color(0xFFF2F6F8), Color(0xFFDCE7EC)],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '${_silverBased ? '612.36 g silver' : '87.48 g gold'} = '
              '${_formatRupees(rates.nisab(silverBased: _silverBased))} nisab',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.emerald,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${rates.source}${rates.isFromCache ? ' (last saved)' : ''}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.helper, fontSize: 12),
            ),
          ] else
            Padding(
              padding: const EdgeInsets.only(top: 4, right: 8),
              child: Text(
                _ratesLoading
                    ? 'Loading…'
                    : (_ratesError ?? "Today's rate will load automatically."),
                style: const TextStyle(color: AppColors.helper),
              ),
            ),
          if (_ratesError != null && rates != null) ...[
            const SizedBox(height: 4),
            Text(
              _ratesError!,
              style: const TextStyle(color: AppColors.helper, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }

  Widget _rateTile({
    required String label,
    required String price,
    required IconData icon,
    required List<Color> colors,
    required List<Color> tileColors,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: tileColors,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white),
        boxShadow: [
          BoxShadow(
            color: colors.last.withValues(alpha: 0.30),
            offset: const Offset(4, 6),
            blurRadius: 12,
          ),
        ],
      ),
      child: Row(
        children: [
          IconBadge(icon: icon, colors: colors, size: 42),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.helper,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
                Text(
                  price,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatRupees(double amount) {
    final digits = amount.round().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
      buffer.write(digits[i]);
    }
    return 'Rs $buffer';
  }

  // --------------------------------------------------------------- Assets
  Widget _buildAssetsStep() {
    return Form(
      key: _assetsFormKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
        children: [
          const StepTitle(
            icon: AppIcons.assets,
            title: 'Assets',
            description: 'Sirf amount likhein — khali = 0',
          ),
          const SizedBox(height: 18),
          _amountField(
            key: const Key('cashField'),
            controller: _cashController,
            label: 'Cash',
            icon: AppIcons.cash,
            suffix: 'PKR',
          ),
          const SizedBox(height: 14),
          _amountField(
            key: const Key('bankField'),
            controller: _bankController,
            label: 'Bank balance',
            icon: AppIcons.bank,
            suffix: 'PKR',
          ),
          const SizedBox(height: 14),
          _amountField(
            key: const Key('otherAssetsField'),
            controller: _otherAssetsController,
            label: 'Other assets',
            icon: AppIcons.other,
            suffix: 'PKR',
          ),
          const SizedBox(height: 14),
          _amountField(
            key: const Key('liabilitiesField'),
            controller: _liabilitiesController,
            label: 'Liabilities (minus)',
            icon: AppIcons.liabilities,
            suffix: 'PKR',
          ),
          const SizedBox(height: 14),
          Soft3DCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: SwitchListTile(
              key: const Key('hijriYearField'),
              contentPadding: EdgeInsets.zero,
              value: _oneHijriYear,
              onChanged: (value) => setState(() => _oneHijriYear = value),
              secondary: const IconBadge(icon: AppIcons.hijri, size: 42),
              title: const Text(
                '1 Hijri year complete',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(height: 20),
          ActionRow(
            primaryLabel: 'Review details',
            primaryIcon: Icons.fact_check_rounded,
            onPrimary: _reviewAssets,
            secondaryLabel: 'Back',
            onSecondary: () => setState(() => _step = 0),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------------------- Review
  Widget _buildReviewStep() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
      children: [
        const StepTitle(icon: AppIcons.review, title: 'Review'),
        const SizedBox(height: 18),
        _buildResultCard(),
        const SizedBox(height: 16),
        _reviewCard(
          title: 'Nisab',
          icon: AppIcons.nisab,
          rows: [
            _ReviewRow(
              Icons.balance_rounded,
              'Standard',
              _silverBased ? 'Silver' : 'Gold',
            ),
            _ReviewRow(
              Icons.payments_rounded,
              'Nisab',
              _display(_nisabController),
            ),
            _ReviewRow(
              Icons.percent_rounded,
              'Rate',
              '${_display(_zakatRateController)}%',
            ),
            _ReviewRow(
              AppIcons.date,
              'Date',
              _valuationDate == null
                  ? '—'
                  : _formatDate(_valuationDate!),
            ),
          ],
          onEdit: () => setState(() => _step = 0),
        ),
        const SizedBox(height: 14),
        _reviewCard(
          title: 'Assets',
          icon: AppIcons.assets,
          rows: [
            _ReviewRow(AppIcons.cash, 'Cash', _display(_cashController)),
            _ReviewRow(AppIcons.bank, 'Bank', _display(_bankController)),
            _ReviewRow(
              AppIcons.other,
              'Other',
              _display(_otherAssetsController),
            ),
            _ReviewRow(
              AppIcons.liabilities,
              'Liabilities',
              _display(_liabilitiesController),
            ),
            _ReviewRow(
              AppIcons.hijri,
              '1 Hijri year',
              _oneHijriYear ? 'Yes' : 'No',
            ),
          ],
          onEdit: () => setState(() => _step = 1),
        ),
        const SizedBox(height: 14),
        _buildCalculationDetails(),
        const SizedBox(height: 20),
        ActionRow(
          primaryLabel: 'Finish review',
          primaryIcon: Icons.check_circle_rounded,
          onPrimary: () => setState(
            () => _message =
                'Review acknowledged. No Zakat amount was calculated.',
          ),
          secondaryLabel: 'Back',
          onSecondary: () => setState(() => _step = 1),
        ),
      ],
    );
  }

  Widget _buildResultCard() {
    final result = _calculationResult;
    final isEligible = result?.isEligible == true;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.emeraldBright, AppColors.emerald],
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.goldBright.withValues(alpha: 0.6)),
        boxShadow: [
          BoxShadow(
            color: AppColors.emerald.withValues(alpha: 0.45),
            offset: const Offset(6, 12),
            blurRadius: 22,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const IconBadge(
                icon: AppIcons.result,
                colors: [AppColors.goldBright, AppColors.gold],
                size: 48,
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Zakat due',
                  style: TextStyle(color: Colors.white70, fontSize: 15),
                ),
              ),
              Icon(
                isEligible
                    ? Icons.check_circle_rounded
                    : Icons.info_rounded,
                color: AppColors.goldBright,
                size: 28,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            _formatAmount(result?.zakatDue),
            key: const Key('zakatAmountResult'),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 34,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            isEligible ? 'Zakat due hai' : 'Nisab se kam hai',
            style: const TextStyle(
              color: AppColors.goldBright,
              fontWeight: FontWeight.w700,
            ),
          ),
          const Divider(color: Colors.white24, height: 28),
          _resultRow(
            'Net zakatable wealth:',
            _formatAmount(result?.netZakatableAmount),
          ),
          const SizedBox(height: 8),
          _resultRow('Nisab:', _formatAmount(result?.nisabAmount)),
        ],
      ),
    );
  }

  Widget _resultRow(String label, String value) {
    return Row(
      children: [
        Expanded(
          child: Text(label, style: const TextStyle(color: Colors.white70)),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCalculationDetails() {
    final result = _calculationResult;
    final isEligible = result?.isEligible == true;

    return Soft3DCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              IconBadge(icon: Icons.calculate_rounded, size: 42),
              SizedBox(width: 12),
              Text(
                'Calculation',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _calculationStep(
            1,
            'Total assets',
            '${_formatAmount(_parseAmount(_cashController))} + '
                '${_formatAmount(_parseAmount(_bankController))} + '
                '${_formatAmount(_parseAmount(_otherAssetsController))} '
                '= ${_formatAmount(result?.totalAssets)}',
          ),
          _calculationStep(
            2,
            'Net wealth',
            '${_formatAmount(result?.totalAssets)} − '
                '${_formatAmount(_parseAmount(_liabilitiesController))} '
                '= ${_formatAmount(result?.netZakatableAmount)}',
          ),
          _calculationStep(
            3,
            'Nisab check',
            '${_formatAmount(result?.netZakatableAmount)} '
                '${isEligible ? '≥' : '<'} '
                '${_formatAmount(result?.nisabAmount)}',
          ),
          _calculationStep(
            4,
            'Zakat',
            isEligible
                ? '${_formatAmount(result?.netZakatableAmount)} × '
                      '${_display(_zakatRateController)}% '
                      '= ${_formatAmount(result?.zakatDue)}'
                : 'Below nisab = ${_formatAmount(result?.zakatDue)}',
          ),
        ],
      ),
    );
  }

  Widget _calculationStep(int number, String title, String detail) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.goldBright, AppColors.gold],
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Color(0x66B08A3E),
                  offset: Offset(2, 4),
                  blurRadius: 8,
                ),
              ],
            ),
            child: Text(
              '$number',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  detail,
                  style: const TextStyle(color: AppColors.helper),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _reviewCard({
    required String title,
    required IconData icon,
    required List<_ReviewRow> rows,
    required VoidCallback onEdit,
  }) {
    return Soft3DCard(
      padding: const EdgeInsets.fromLTRB(18, 14, 10, 14),
      child: Column(
        children: [
          Row(
            children: [
              IconBadge(icon: icon, size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Edit',
                onPressed: onEdit,
                icon: const Icon(
                  Icons.edit_rounded,
                  color: AppColors.emeraldBright,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final row in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Icon(row.icon, size: 20, color: AppColors.gold),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      row.label,
                      style: const TextStyle(color: AppColors.helper),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Text(
                      row.value,
                      textAlign: TextAlign.right,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _amountField({
    required Key key,
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? suffix,
    bool required = false,
    double? maxValue,
    String? requiredMessage,
  }) {
    return Soft3DCard(
      padding: EdgeInsets.zero,
      child: TextFormField(
        key: key,
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
        inputFormatters: [
          LengthLimitingTextInputFormatter(15),
          FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
        ],
        decoration: InputDecoration(
          labelText: label,
          hintText: '0',
          suffixText: suffix,
          suffixStyle: const TextStyle(
            color: AppColors.helper,
            fontWeight: FontWeight.w700,
          ),
          prefixIcon: Padding(
            padding: const EdgeInsets.all(10),
            child: IconBadge(icon: icon, size: 38),
          ),
        ),
        validator: required
            ? (value) {
                final amount = double.tryParse(value ?? '');
                if (amount == null || amount <= 0) {
                  return requiredMessage ??
                      'Enter a nisab amount greater than zero.';
                }
                if (maxValue != null && amount > maxValue) {
                  return 'Enter a value between 0 and $maxValue.';
                }
                return null;
              }
            : null,
      ),
    );
  }

  Future<void> _pickDate() async {
    final today = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _valuationDate ?? today,
      firstDate: DateTime(2000),
      lastDate: today,
    );
    if (picked != null) {
      setState(() => _valuationDate = picked);
    }
  }

  void _continueToAssets() {
    if (_nisabFormKey.currentState?.validate() != true) {
      return;
    }
    if (_valuationDate == null) {
      setState(() => _message = 'Select a valuation date before continuing.');
      return;
    }
    setState(() {
      _message = null;
      _step = 1;
    });
  }

  void _reviewAssets() {
    if (_assetsFormKey.currentState?.validate() != true) {
      return;
    }
    final result = _calculationService.calculatePkr(
      nisabAmount: double.parse(_nisabController.text),
      zakatRate: _parseAmount(_zakatRateController) / 100,
      cash: _parseAmount(_cashController),
      bankBalance: _parseAmount(_bankController),
      otherAssets: _parseAmount(_otherAssetsController),
      liabilities: _parseAmount(_liabilitiesController),
    );
    // Zakat is only due when the amount reaches the nisab AND one
    // Hijri year is complete. Otherwise stay on the Assets screen
    // and show a red popup in simple English.
    final problems = <String>[
      if (result.netZakatableAmount < result.nisabAmount)
        'Your amount is less than the nisab.',
      if (!_oneHijriYear) '1 Hijri year is not complete yet.',
    ];
    if (problems.isNotEmpty) {
      _showZakatNotDuePopup(result, problems);
      return;
    }
    setState(() {
      _message = null;
      _step = 2;
      _calculationResult = result;
    });
  }

  void _showZakatNotDuePopup(
    ZakatCalculationResult result,
    List<String> problems,
  ) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFFC62828),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
        icon: const Icon(
          Icons.warning_amber_rounded,
          color: Colors.white,
          size: 44,
        ),
        title: const Text(
          'Zakat is not due',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final problem in problems)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  problem,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                ),
              ),
            const SizedBox(height: 6),
            Text(
              'Your amount: ${_formatAmount(result.netZakatableAmount)}\n'
              'Nisab: ${_formatAmount(result.nisabAmount)}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70),
            ),
          ],
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFFC62828),
            ),
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _reset() {
    _nisabController.clear();
    _zakatRateController.clear();
    _sourceController.clear();
    _cashController.clear();
    _bankController.clear();
    _otherAssetsController.clear();
    _liabilitiesController.clear();
    setState(() {
      _step = 0;
      _silverBased = true;
      _oneHijriYear = false;
      _valuationDate = null;
      _message = null;
      _calculationResult = null;
      _autoNisabText = null;
    });
    final rates = _rates;
    if (rates != null) {
      _applyRates(rates, force: true);
    } else {
      _loadRates(force: true);
    }
  }

  String _display(TextEditingController controller) {
    return controller.text.isEmpty ? '0' : controller.text;
  }

  double _parseAmount(TextEditingController controller) {
    return double.tryParse(controller.text) ?? 0;
  }

  String _formatAmount(double? amount) {
    return amount == null
        ? '—'
        : 'Rs ${amount.toStringAsFixed(2)}';
  }

  String _formatDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }
}

class _ReviewRow {
  const _ReviewRow(this.icon, this.label, this.value);

  final IconData icon;
  final String label;
  final String value;
}
