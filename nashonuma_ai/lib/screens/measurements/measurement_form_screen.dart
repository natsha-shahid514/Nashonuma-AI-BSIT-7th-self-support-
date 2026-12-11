import 'package:flutter/services.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../app/routes.dart';
import '../../data/measurement_repository.dart';
import '../../models/child.dart';
import '../../models/measurement.dart';
import '../../models/measurement_checks.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../utils/age.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';
import '../../widgets/child_tile.dart';
import 'measurement_detail_screen.dart';

/// How the form was closed, when the caller needs to know.
enum MeasurementFormResult {
  /// The visit was deleted from the edit form.
  deleted,
}

/// What the measurement form needs: whose measurement, and the one being edited (if any).
class MeasurementFormArgs {
  const MeasurementFormArgs({required this.child, this.existing});

  final Child child;
  final Measurement? existing;
}

/// Records a new visit's measurements, or edits/deletes an existing one.
class MeasurementFormScreen extends StatefulWidget {
  const MeasurementFormScreen({super.key, required this.args, this.today});

  final MeasurementFormArgs args;

  /// Fixed "today" for tests.
  final DateTime? today;

  @override
  State<MeasurementFormScreen> createState() => _MeasurementFormScreenState();
}

class _MeasurementFormScreenState extends State<MeasurementFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _dateField = TextEditingController();
  final _height = TextEditingController();
  final _weight = TextEditingController();
  final _muac = TextEditingController();
  final _notes = TextEditingController();
  late DateTime _date;
  late HeightMethod _method;
  bool _methodChosen = false;
  bool _oedema = false;
  bool _saving = false;
  bool _showEmptyError = false;

  Child get _child => widget.args.child;
  Measurement? get _existing => widget.args.existing;
  bool get _isEdit => _existing != null;
  DateTime get _today => dateOnly(widget.today ?? DateTime.now());
  int get _ageMonths => Age.between(_child.dateOfBirth, _date).totalMonths;

  @override
  void initState() {
    super.initState();
    final m = _existing;
    _setDate(m?.measuredOn ?? _today);
    _method = HeightMethod.recommendedFor(_ageMonths);
    if (m != null) {
      if (m.heightMethod != null) {
        _method = m.heightMethod!;
        _methodChosen = true;
      }
      _height.text = m.heightCm == null ? '' : formatMeasure(m.heightCm!);
      _weight.text = m.weightKg == null ? '' : formatMeasure(m.weightKg!, decimals: 2);
      _muac.text = m.muacCm == null ? '' : formatMeasure(m.muacCm!);
      _oedema = m.oedema;
      _notes.text = m.notes ?? '';
    }
  }

  @override
  void dispose() {
    for (final c in [_dateField, _height, _weight, _muac, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  void _setDate(DateTime d) {
    _date = dateOnly(d);
    _dateField.text = DateFormat('d MMMM y').format(_date);
    // Follow the WHO method for the new age unless the user picked one.
    if (!_methodChosen) _method = HeightMethod.recommendedFor(_ageMonths);
  }

  Future<void> _pickDate() async {
    final latest = _today;
    final picked = await showDatePicker(
      context: context,
      initialDate: _date.isAfter(latest) ? latest : _date,
      firstDate: _child.dateOfBirth,
      lastDate: latest,
      helpText: 'Measurement date',
    );
    if (picked != null) setState(() => _setDate(picked));
  }

  Measurement _build() {
    final height = parseMeasure(_height.text);
    final notes = _notes.text.trim();
    final now = DateTime.now();
    return Measurement(
      id: _existing?.id,
      childId: _child.id!,
      measuredOn: _date,
      heightCm: height == null ? null : double.parse(height.toStringAsFixed(1)),
      heightMethod: height == null ? null : _method,
      weightKg: switch (parseMeasure(_weight.text)) {
        final w? => double.parse(w.toStringAsFixed(2)),
        _ => null,
      },
      muacCm: switch (parseMeasure(_muac.text)) {
        final m? => double.parse(m.toStringAsFixed(1)),
        _ => null,
      },
      oedema: _oedema,
      notes: notes.isEmpty ? null : notes,
      createdAt: _existing?.createdAt ?? now,
      updatedAt: now,
    );
  }

  Future<void> _save() async {
    final empty = [_height, _weight, _muac].every((c) => c.text.trim().isEmpty);
    setState(() => _showEmptyError = empty);
    if (!_formKey.currentState!.validate() || empty) return;

    final repo = AppScope.of(context).measurements;
    final m = _build();
    try {
      final history = await repo.forChild(_child.id!);
      final warnings = measurementWarnings(
        m,
        _child,
        previousMeasurement(history, m.measuredOn, excludeId: m.id),
      );
      if (warnings.isNotEmpty && !await _confirmWarnings(warnings)) return;
      if (!mounted) return;
      // Show the spinner only once saving is confirmed, not behind the dialog.
      setState(() => _saving = true);
      final navigator = Navigator.of(context);
      final messenger = ScaffoldMessenger.of(context);
      if (_isEdit) {
        await repo.update(m);
        navigator.pop();
        messenger.showSnackBar(const SnackBar(content: Text('Measurement updated')));
      } else {
        final saved = await repo.create(m);
        // Show the WHO result straight away, in place of the form.
        navigator.pushReplacementNamed(
          AppRoutes.measurementDetail,
          arguments: MeasurementDetailArgs(child: _child, measurementId: saved.id!),
        );
        messenger.showSnackBar(const SnackBar(content: Text('Measurement saved')));
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Could not save. Please try again.')));
    }
  }

  Future<bool> _confirmWarnings(List<String> warnings) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.fact_check_outlined, color: AppColors.warning),
        title: const Text('Please check'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final w in warnings)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Text('• $w'),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Go back')),
          TextButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Save anyway')),
        ],
      ),
    );
    return result ?? false;
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this measurement?'),
        content: Text(
          'The visit on ${DateFormat('d MMM y').format(_existing!.measuredOn)} '
          'will be removed permanently.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    await AppScope.of(context).measurements.delete(_existing!.id!);
    navigator.pop(MeasurementFormResult.deleted);
    messenger.showSnackBar(const SnackBar(content: Text('Measurement deleted')));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final age = Age.between(_child.dateOfBirth, _date);
    final muacApplies =
        _ageMonths >= MeasurementLimits.muacMinMonths && _ageMonths <= MeasurementLimits.muacMaxMonths;
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit measurement' : 'New measurement'),
        actions: [
          if (_isEdit)
            IconButton(tooltip: 'Delete', icon: const Icon(Icons.delete_outline_rounded), onPressed: _delete),
        ],
      ),
      body: Form(
        key: _formKey,
        // Not lazy, so validation covers fields scrolled out of view.
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.sm, AppSpacing.xl, AppSpacing.xxl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  children: [
                    ChildAvatar(sex: _child.sex, size: 40),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_child.code, style: text.titleSmall?.copyWith(letterSpacing: 0.6)),
                          Text('${_child.sex.label} · age on this date: ${age.label}', style: text.bodySmall),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              _Label('Date of measurement'),
              TextFormField(
                controller: _dateField,
                readOnly: true,
                onTap: _pickDate,
                validator: (_) => validateMeasuredOn(_date, _child, _today),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.event_outlined),
                  suffixIcon: Icon(Icons.calendar_month_rounded),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              _Label('Height or length'),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<HeightMethod>(
                  segments: [
                    for (final m in HeightMethod.values) ButtonSegment(value: m, label: Text(m.description)),
                  ],
                  selected: {_method},
                  showSelectedIcon: false,
                  onSelectionChanged: (v) => setState(() {
                    _method = v.first;
                    _methodChosen = true;
                  }),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.xs, 0, AppSpacing.sm),
                child: Text(
                  'WHO: length lying down under 2 years, standing height from 2 years.',
                  style: text.bodySmall,
                ),
              ),
              _NumberField(
                controller: _height,
                label: _method == HeightMethod.length ? 'Length' : 'Height',
                unit: 'cm',
                icon: Icons.height_rounded,
                validator: (v) => validateMeasureField(
                  v ?? '',
                  min: MeasurementLimits.heightMin,
                  max: MeasurementLimits.heightMax,
                  unit: 'cm',
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              _NumberField(
                controller: _weight,
                label: 'Weight',
                unit: 'kg',
                icon: Icons.monitor_weight_outlined,
                validator: (v) => validateMeasureField(
                  v ?? '',
                  min: MeasurementLimits.weightMin,
                  max: MeasurementLimits.weightMax,
                  unit: 'kg',
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              _NumberField(
                controller: _muac,
                label: 'MUAC (mid-upper arm)',
                unit: 'cm',
                icon: Icons.straighten_rounded,
                helper: muacApplies ? null : 'MUAC cut-offs apply to 6–59 months; optional at this age.',
                validator: (v) => validateMeasureField(
                  v ?? '',
                  min: MeasurementLimits.muacMin,
                  max: MeasurementLimits.muacMax,
                  unit: 'cm',
                ),
              ),
              if (_showEmptyError)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm, left: AppSpacing.md),
                  child: Text(
                    'Enter at least one of height, weight or MUAC',
                    style: text.bodySmall?.copyWith(color: AppColors.danger),
                  ),
                ),
              const SizedBox(height: AppSpacing.md),
              SwitchListTile(
                value: _oedema,
                onChanged: (v) => setState(() => _oedema = v),
                contentPadding: EdgeInsets.zero,
                title: Text('Bilateral pitting oedema', style: text.titleSmall),
                subtitle: Text(
                  'Press both feet with your thumbs for 3 seconds. Oedema is present if a dent '
                  'remains on both feet.',
                  style: text.bodySmall,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              _Label('Notes (optional)'),
              TextFormField(
                controller: _notes,
                maxLength: 200,
                maxLines: 3,
                minLines: 2,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'E.g. child was unwell, measured with clothes on',
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                label: _isEdit ? 'Save changes' : 'Save measurement',
                icon: Icons.check_rounded,
                isLoading: _saving,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
    child: Text(text, style: Theme.of(context).textTheme.titleSmall),
  );
}

class _NumberField extends StatelessWidget {
  const _NumberField({
    required this.controller,
    required this.label,
    required this.unit,
    required this.icon,
    required this.validator,
    this.helper,
  });

  final TextEditingController controller;
  final String label;
  final String unit;
  final IconData icon;
  final FormFieldValidator<String> validator;
  final String? helper;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
    textInputAction: TextInputAction.next,
    validator: validator,
    decoration: InputDecoration(
      labelText: label,
      suffixText: unit,
      prefixIcon: Icon(icon),
      helperText: helper,
      helperMaxLines: 2,
    ),
  );
}
