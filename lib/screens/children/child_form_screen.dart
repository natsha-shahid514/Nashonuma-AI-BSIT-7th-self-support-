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
import '../../l10n/format.dart';
import '../../l10n/translate.dart';

/// Registers a new child, or edits [existing].
///
/// Collects sex, date of birth, an optional name and optional notes. The anonymised ID is generated on save.
class ChildFormScreen extends StatefulWidget {
  const ChildFormScreen({super.key, this.existing, this.today});

  /// Longest name accepted.
  static const maxNameLength = 60;

  final Child? existing;

  /// Fixed "today" for tests.
  final DateTime? today;

  @override
  State<ChildFormScreen> createState() => _ChildFormScreenState();
}

class _ChildFormScreenState extends State<ChildFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _dobField = TextEditingController();
  final _name = TextEditingController();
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
      _name.text = c.name ?? '';
      _notes.text = c.notes ?? '';
    }
  }

  @override
  void dispose() {
    _dobField.dispose();
    _name.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _setDob(DateTime d) => _dob = dateOnly(d);

  /// Shows [_dob] in the field in the app's language. Needs the context, so it
  /// runs from [didChangeDependencies] rather than [initState].
  void _syncDobText() => _dobField.text = _dob == null ? '' : formatDate(context, _dob!, 'd MMMM y');

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncDobText();
  }

  Future<void> _pickDob() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dob ?? DateTime(_today.year - 2, _today.month, _today.day),
      firstDate: _earliestDob,
      lastDate: _today,
      helpText: context.tr('Date of birth'),
      initialEntryMode: DatePickerEntryMode.calendar,
    );
    if (picked != null) {
      setState(() {
        _setDob(picked);
        _syncDobText();
      });
    }
  }

  String? _validateDob(String? _) {
    final d = _dob;
    if (d == null) return context.tr('Enter the date of birth');
    if (d.isAfter(_today)) return context.tr('Date of birth cannot be in the future');
    if (d.isBefore(_earliestDob)) {
      return context.tr('Only children and adolescents up to {years} years', {'years': Age.maxYears});
    }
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
    final updatedMessage = context.tr('Profile updated');
    final failedMessage = context.tr('Could not save. Please try again.');
    // Filled in with the new ID once it exists; read now because context can't be used after an await.
    final registeredTemplate = context.tr('Registered {code}');
    try {
      if (_isEdit) {
        await repo.update(
          widget.existing!.copyWith(
            sex: _sex,
            dateOfBirth: _dob,
            dobEstimated: _dobEstimated,
            name: () => _name.text,
            notes: () => _notes.text,
          ),
        );
        navigator.pop();
        messenger.showSnackBar(SnackBar(content: Text(updatedMessage)));
      } else {
        final child = await repo.create(
          sex: _sex!,
          dateOfBirth: _dob!,
          dobEstimated: _dobEstimated,
          name: _name.text,
          notes: _notes.text,
        );
        navigator.pushReplacementNamed(AppRoutes.childDetail, arguments: child.id);
        messenger.showSnackBar(SnackBar(
          content: Text(registeredTemplate.replaceAll('{code}', child.code)),
        ));
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(SnackBar(content: Text(failedMessage)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final age = _dob == null ? null : Age.between(_dob!, _today);
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit
            ? context.tr('Edit {code}', {'code': widget.existing!.code})
            : context.tr('Register a child'))),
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
              Text(context.tr('Name (optional)'), style: text.titleSmall),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                controller: _name,
                maxLength: ChildFormScreen.maxNameLength,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  hintText: context.tr('The child\'s name'),
                  prefixIcon: const Icon(Icons.person_outline_rounded),
                  counterText: '',
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Text(context.tr('Sex'), style: text.titleSmall),
              const SizedBox(height: AppSpacing.sm),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<Sex>(
                  segments: [
                    for (final s in Sex.values)
                      ButtonSegment(value: s, label: Text(sexLabel(context, s))),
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
                  child: Text(context.tr('Choose boy or girl'), style: text.bodySmall?.copyWith(color: AppColors.danger)),
                ),
              const SizedBox(height: AppSpacing.xl),
              Text(context.tr('Date of birth'), style: text.titleSmall),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                controller: _dobField,
                readOnly: true,
                onTap: _pickDob,
                validator: _validateDob,
                decoration: InputDecoration(
                  hintText: context.tr('Choose a date'),
                  prefixIcon: Icon(Icons.cake_outlined),
                  suffixIcon: Icon(Icons.calendar_month_rounded),
                ),
              ),
              if (age != null && !age.isNegative)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm, left: AppSpacing.md),
                  child: Text(context.tr('Age today: {age}', {'age': ageLabel(context, age)}), style: text.bodySmall),
                ),
              CheckboxListTile(
                value: _dobEstimated,
                onChanged: (v) => setState(() => _dobEstimated = v ?? false),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(context.tr('Date of birth is estimated'), style: text.bodyMedium),
                subtitle: Text(context.tr('Tick if the exact date is not known.'), style: text.bodySmall),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(context.tr('Notes (optional)'), style: text.titleSmall),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                controller: _notes,
                maxLength: 200,
                maxLines: 3,
                minLines: 2,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: context.tr('E.g. school class or area. Do not enter phone numbers or addresses.'),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                label: _isEdit ? context.tr('Save changes') : context.tr('Register child'),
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
                Text(context.tr('Every child gets an anonymised ID such as NA-7K3P2Q. Write it on the child\'s paper record to find them again. A name is optional; it stays on this phone and appears only inside the app and on PDF reports.'),
                  style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
                ),
                if (!context.isUrdu) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'ہر بچے کو ایک خفیہ شناختی نمبر ملتا ہے۔ نام اختیاری ہے اور صرف ایپ اور PDF رپورٹ میں نظر آتا ہے۔',
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.right,
                    style: AppTypography.urdu(text.bodySmall).copyWith(color: AppColors.textSecondary),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
