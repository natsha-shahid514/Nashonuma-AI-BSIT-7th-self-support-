import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../app/routes.dart';
import '../../models/child.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../utils/age.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';

/// Registers a new child, or edits [existing].
///
/// Only non-identifying details are collected: sex, date of birth and
/// optional notes. The anonymised ID is generated on save.
class ChildFormScreen extends StatefulWidget {
  const ChildFormScreen({super.key, this.existing, this.today});

  final Child? existing;

  /// Fixed "today" for tests.
  final DateTime? today;

  @override
  State<ChildFormScreen> createState() => _ChildFormScreenState();
}

class _ChildFormScreenState extends State<ChildFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _dobField = TextEditingController();
  final _notes = TextEditingController();
  Sex? _sex;
  DateTime? _dob;
  bool _dobEstimated = false;
  bool _saving = false;
  bool _triedSave = false;

  bool get _isEdit => widget.existing != null;
  DateTime get _today => dateOnly(widget.today ?? DateTime.now());
  DateTime get _earliestDob => DateTime(_today.year - Age.maxYears, _today.month, _today.day);

  @override
  void initState() {
    super.initState();
    final c = widget.existing;
    if (c != null) {
      _sex = c.sex;
      _setDob(c.dateOfBirth);
      _dobEstimated = c.dobEstimated;
      _notes.text = c.notes ?? '';
    }
  }

  @override
  void dispose() {
    _dobField.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _setDob(DateTime d) {
    _dob = dateOnly(d);
    _dobField.text = DateFormat('d MMMM y').format(_dob!);
  }

  Future<void> _pickDob() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dob ?? DateTime(_today.year - 2, _today.month, _today.day),
      firstDate: _earliestDob,
      lastDate: _today,
      helpText: 'Date of birth',
      initialEntryMode: DatePickerEntryMode.calendar,
    );
    if (picked != null) setState(() => _setDob(picked));
  }

  String? _validateDob(String? _) {
    final d = _dob;
    if (d == null) return 'Enter the date of birth';
    if (d.isAfter(_today)) return 'Date of birth cannot be in the future';
    if (d.isBefore(_earliestDob)) return 'Only children and adolescents up to ${Age.maxYears} years';
    return null;
  }

  Future<void> _save() async {
    setState(() => _triedSave = true);
    final valid = _formKey.currentState!.validate();
    if (!valid || _sex == null || _dob == null) return;

    setState(() => _saving = true);
    final repo = AppScope.of(context).children;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (_isEdit) {
        await repo.update(
          widget.existing!.copyWith(
            sex: _sex,
            dateOfBirth: _dob,
            dobEstimated: _dobEstimated,
            notes: () => _notes.text,
          ),
        );
        navigator.pop();
        messenger.showSnackBar(const SnackBar(content: Text('Profile updated')));
      } else {
        final child = await repo.create(
          sex: _sex!,
          dateOfBirth: _dob!,
          dobEstimated: _dobEstimated,
          notes: _notes.text,
        );
        navigator.pushReplacementNamed(AppRoutes.childDetail, arguments: child.id);
        messenger.showSnackBar(SnackBar(content: Text('Registered ${child.code}')));
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(const SnackBar(content: Text('Could not save. Please try again.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final age = _dob == null ? null : Age.between(_dob!, _today);
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit ${widget.existing!.code}' : 'Register a child')),
      body: Form(
        key: _formKey,
        // Not a lazy ListView: every field must stay built so Form.validate
        // checks fields that are scrolled out of view.
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.sm, AppSpacing.xl, AppSpacing.xxl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!_isEdit) ...[const _PrivacyNote(), const SizedBox(height: AppSpacing.xl)],
              Text('Sex', style: text.titleSmall),
              const SizedBox(height: AppSpacing.sm),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<Sex>(
                  segments: [
                    for (final s in Sex.values)
                      ButtonSegment(value: s, label: Text('${s.label} · ${s.urdu}')),
                  ],
                  selected: {?_sex},
                  emptySelectionAllowed: true,
                  showSelectedIcon: false,
                  onSelectionChanged: (v) => setState(() => _sex = v.isEmpty ? _sex : v.first),
                ),
              ),
              if (_triedSave && _sex == null)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm, left: AppSpacing.md),
                  child: Text('Choose boy or girl', style: text.bodySmall?.copyWith(color: AppColors.danger)),
                ),
              const SizedBox(height: AppSpacing.xl),
              Text('Date of birth', style: text.titleSmall),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                controller: _dobField,
                readOnly: true,
                onTap: _pickDob,
                validator: _validateDob,
                decoration: const InputDecoration(
                  hintText: 'Choose a date',
                  prefixIcon: Icon(Icons.cake_outlined),
                  suffixIcon: Icon(Icons.calendar_month_rounded),
                ),
              ),
              if (age != null && !age.isNegative)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm, left: AppSpacing.md),
                  child: Text('Age today: ${age.label}', style: text.bodySmall),
                ),
              CheckboxListTile(
                value: _dobEstimated,
                onChanged: (v) => setState(() => _dobEstimated = v ?? false),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text('Date of birth is estimated', style: text.bodyMedium),
                subtitle: Text('Tick if the exact date is not known.', style: text.bodySmall),
              ),
              const SizedBox(height: AppSpacing.md),
              Text('Notes (optional)', style: text.titleSmall),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                controller: _notes,
                maxLength: 200,
                maxLines: 3,
                minLines: 2,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'E.g. school class or area. Do not enter names or phone numbers.',
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                label: _isEdit ? 'Save changes' : 'Register child',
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

class _PrivacyNote extends StatelessWidget {
  const _PrivacyNote();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AppCard(
      color: AppColors.infoLight,
      borderColor: AppColors.info.withValues(alpha: 0.25),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.lock_outline_rounded, color: AppColors.info),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'No names are stored. The child gets an anonymised ID such as NA-7K3P2Q. '
                  'Write it on the child\'s paper record to find them again.',
                  style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'بچے کا نام محفوظ نہیں کیا جاتا، صرف ایک خفیہ شناختی نمبر دیا جاتا ہے۔',
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.right,
                  style: AppTypography.urdu(text.bodySmall).copyWith(color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
