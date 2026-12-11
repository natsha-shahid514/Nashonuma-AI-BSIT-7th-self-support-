import 'package:flutter/services.dart';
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
import '../../l10n/format.dart';
import '../../l10n/translate.dart';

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

  /// Shows [_date] in the field in the app's language. Needs the context, so it
  /// runs from [didChangeDependencies] rather than [initState].
  void _syncDateText() => _dateField.text = formatDate(context, _date, 'd MMMM y');

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncDateText();
  }

  void _setDate(DateTime d) {
    _date = dateOnly(d);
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
      helpText: context.tr('Measurement date'),
    );
    if (picked != null) {
      setState(() {
        _setDate(picked);
        _syncDateText();
      });
    }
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
    // Read now: the context can't be used after the awaits below.
    final updatedMessage = context.tr('Measurement updated');
    final savedMessage = context.tr('Measurement saved');
    final failedMessage = context.tr('Could not save. Please try again.');
    final translate = context.tr;
    try {
      final history = await repo.forChild(_child.id!);
      final warnings = measurementWarnings(
        m,
        _child,
        previousMeasurement(history, m.measuredOn, excludeId: m.id),
        tr: translate,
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
        messenger.showSnackBar(SnackBar(content: Text(updatedMessage)));
      } else {
        final saved = await repo.create(m);
        // The visit this child was due for has now happened.
        if (mounted) await AppScope.of(context).reminders.clearFollowUp(_child.id!);
        // Show the WHO result straight away, in place of the form.
        navigator.pushReplacementNamed(
          AppRoutes.measurementDetail,
          arguments: MeasurementDetailArgs(child: _child, measurementId: saved.id!),
        );
        messenger.showSnackBar(SnackBar(content: Text(savedMessage)));
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(failedMessage)));
    }
  }

  Future<bool> _confirmWarnings(List<String> warnings) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.fact_check_outlined, color: AppColors.warning),
        title: Text(context.tr('Please check')),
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
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(context.tr('Go back'))),
          TextButton(onPressed: () => Navigator.of(context).pop(true), child: Text(context.tr('Save anyway'))),
        ],
      ),
    );
    return result ?? false;
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('Delete this measurement?')),
        content: Text(
          context.tr('The visit on {date} will be removed permanently.',
              {'date': formatDate(context, _existing!.measuredOn)}),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(context.tr('Cancel'))),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: Text(context.tr('Delete')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final deletedMessage = context.tr('Measurement deleted');
    await AppScope.of(context).measurements.delete(_existing!.id!);
    navigator.pop(MeasurementFormResult.deleted);
    messenger.showSnackBar(SnackBar(content: Text(deletedMessage)));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final age = Age.between(_child.dateOfBirth, _date);
    final muacApplies =
        _ageMonths >= MeasurementLimits.muacMinMonths && _ageMonths <= MeasurementLimits.muacMaxMonths;
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? context.tr('Edit measurement') : context.tr('New measurement')),
        actions: [
          if (_isEdit)
            IconButton(tooltip: context.tr('Delete'), icon: const Icon(Icons.delete_outline_rounded), onPressed: _delete),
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
                          Text(
                            context.tr('{sex} · age on this date: {age}', {
                              'sex': sexLabel(context, _child.sex, bilingual: false),
                              'age': ageLabel(context, age),
                            }),
                            style: text.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              _Label(context.tr('Date of measurement')),
              TextFormField(
                controller: _dateField,
                readOnly: true,
                onTap: _pickDate,
                validator: (_) => validateMeasuredOn(_date, _child, _today, tr: context.tr),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.event_outlined),
                  suffixIcon: Icon(Icons.calendar_month_rounded),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              _Label(context.tr('Height or length')),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<HeightMethod>(
                  segments: [
                    for (final m in HeightMethod.values) ButtonSegment(value: m, label: Text(context.tr(m.description))),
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
                child: Text(context.tr('WHO: length lying down under 2 years, standing height from 2 years.'),
                  style: text.bodySmall,
                ),
              ),
              _NumberField(
                controller: _height,
                label: context.tr(_method == HeightMethod.length ? 'Length' : 'Height'),
                unit: 'cm',
                icon: Icons.height_rounded,
                validator: (v) => validateMeasureField(
                  v ?? '',
                  min: MeasurementLimits.heightMin,
                  max: MeasurementLimits.heightMax,
                  unit: 'cm',
                  tr: context.tr,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              _NumberField(
                controller: _weight,
                label: context.tr('Weight'),
                unit: 'kg',
                icon: Icons.monitor_weight_outlined,
                validator: (v) => validateMeasureField(
                  v ?? '',
                  min: MeasurementLimits.weightMin,
                  max: MeasurementLimits.weightMax,
                  unit: 'kg',
                  tr: context.tr,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              _NumberField(
                controller: _muac,
                label: context.tr('MUAC (mid-upper arm)'),
                unit: 'cm',
                icon: Icons.straighten_rounded,
                helper: muacApplies ? null : context.tr('MUAC cut-offs apply to 6–59 months; optional at this age.'),
                validator: (v) => validateMeasureField(
                  v ?? '',
                  min: MeasurementLimits.muacMin,
                  max: MeasurementLimits.muacMax,
                  unit: 'cm',
                  tr: context.tr,
                ),
              ),
              if (_showEmptyError)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm, left: AppSpacing.md),
                  child: Text(context.tr('Enter at least one of height, weight or MUAC'),
                    style: text.bodySmall?.copyWith(color: AppColors.danger),
                  ),
                ),
              const SizedBox(height: AppSpacing.md),
              SwitchListTile(
                value: _oedema,
                onChanged: (v) => setState(() => _oedema = v),
                contentPadding: EdgeInsets.zero,
                title: Text(context.tr('Bilateral pitting oedema'), style: text.titleSmall),
                subtitle: Text(context.tr('Press both feet with your thumbs for 3 seconds. Oedema is present if a dent remains on both feet.'),
                  style: text.bodySmall,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              _Label(context.tr('Notes (optional)')),
              TextFormField(
                controller: _notes,
                maxLength: 200,
                maxLines: 3,
                minLines: 2,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: context.tr('E.g. child was unwell, measured with clothes on'),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                label: _isEdit ? context.tr('Save changes') : context.tr('Save measurement'),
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
