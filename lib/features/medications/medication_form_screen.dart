import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../domain/entity.dart';
import '../../domain/medication.dart';
import '../../shared/widgets.dart';
import '../../state/providers.dart';

/// Formulário para adicionar ou editar um medicamento.
class MedicationFormScreen extends ConsumerStatefulWidget {
  const MedicationFormScreen({super.key, this.medication});

  final Medication? medication;

  @override
  ConsumerState<MedicationFormScreen> createState() => _MedicationFormScreenState();
}

class _MedicationFormScreenState extends ConsumerState<MedicationFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _dosage;
  late final TextEditingController _instructions;
  late MedicationForm _form;
  late List<int> _times;
  late DateTime _startDate;
  DateTime? _endDate;
  late bool _reminders;
  late int _colorIndex;
  bool _saving = false;

  bool get _isEditing => widget.medication != null;

  @override
  void initState() {
    super.initState();
    final m = widget.medication;
    _name = TextEditingController(text: m?.name ?? '');
    _dosage = TextEditingController(text: m?.dosage ?? '');
    _instructions = TextEditingController(text: m?.instructions ?? '');
    _form = m?.form ?? MedicationForm.tablet;
    _times = [...?m?.times];
    if (_times.isEmpty) _times = [8 * 60];
    _startDate = m?.startDate ?? dateOnly(DateTime.now());
    _endDate = m?.endDate;
    _reminders = m?.remindersEnabled ?? true;
    _colorIndex = m?.colorIndex ?? 0;
  }

  @override
  void dispose() {
    _name.dispose();
    _dosage.dispose();
    _instructions.dispose();
    super.dispose();
  }

  Future<void> _addTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 12, minute: 0),
      helpText: 'Hora da toma',
    );
    if (picked == null) return;
    final minutes = picked.hour * 60 + picked.minute;
    if (_times.contains(minutes)) return;
    setState(() => _times = [..._times, minutes]..sort());
  }

  Future<DateTime?> _pickDate(DateTime initial, {DateTime? first}) {
    return showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first ?? DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_times.isEmpty) {
      showMessage(context, 'Adicione pelo menos um horário.');
      return;
    }
    final med = Medication(
      id: widget.medication?.id ?? const Uuid().v4(),
      name: _name.text.trim(),
      dosage: _dosage.text.trim(),
      form: _form,
      instructions: _instructions.text.trim(),
      times: _times,
      startDate: _startDate,
      endDate: _endDate,
      remindersEnabled: _reminders,
      colorIndex: _colorIndex,
    );
    setState(() => _saving = true);
    await ref.read(medicationsProvider.notifier).upsert(med);
    if (!mounted) return;
    Navigator.pop(context);
    showMessage(context, _isEditing ? 'Medicamento atualizado.' : '${med.name} adicionado.');
  }

  Future<void> _delete() async {
    final med = widget.medication!;
    final confirmed = await confirmAction(
      context,
      title: 'Remover ${med.name}?',
      message: 'O medicamento e os respetivos lembretes serão removidos.',
      confirmLabel: 'Remover',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    await ref.read(medicationsProvider.notifier).remove(med.id);
    if (!mounted) return;
    Navigator.pop(context);
    showMessage(context, '${med.name} removido.');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final notifications = ref.watch(notificationServiceProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Editar medicamento' : 'Novo medicamento'),
        actions: [
          if (_isEditing)
            IconButton(
              tooltip: 'Remover',
              onPressed: _delete,
              icon: const Icon(Icons.delete_outline_rounded),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Nome do medicamento', hintText: 'Ex.: Paracetamol'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Indique o nome' : null,
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _dosage,
                    decoration: const InputDecoration(labelText: 'Dose', hintText: 'Ex.: 500 mg'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Indique a dose' : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<MedicationForm>(
                    initialValue: _form,
                    decoration: const InputDecoration(labelText: 'Forma'),
                    items: [
                      for (final f in MedicationForm.values) DropdownMenuItem(value: f, child: Text(f.label)),
                    ],
                    onChanged: (v) => setState(() => _form = v ?? _form),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _instructions,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Instruções (opcional)', hintText: 'Ex.: após o jantar'),
            ),

            const SectionHeader('Horários'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final t in _times)
                  InputChip(
                    avatar: const Icon(Icons.alarm_rounded, size: 18),
                    label: Text(formatMinutes(t)),
                    onDeleted: _times.length > 1 ? () => setState(() => _times = [..._times]..remove(t)) : null,
                  ),
                if (_times.length < Medication.maxTimes)
                  ActionChip(
                    avatar: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Adicionar horário'),
                    onPressed: _addTime,
                  ),
              ],
            ),

            const SectionHeader('Duração'),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.play_circle_outline_rounded),
                    title: const Text('Início'),
                    trailing: Text(formatDateShort(_startDate)),
                    onTap: () async {
                      final d = await _pickDate(_startDate);
                      if (d != null) {
                        setState(() {
                          _startDate = d;
                          if (_endDate != null && _endDate!.isBefore(d)) _endDate = d;
                        });
                      }
                    },
                  ),
                  SwitchListTile(
                    secondary: const Icon(Icons.all_inclusive_rounded),
                    title: const Text('Tratamento contínuo'),
                    value: _endDate == null,
                    onChanged: (continuous) => setState(
                      () => _endDate = continuous ? null : _startDate.add(const Duration(days: 7)),
                    ),
                  ),
                  if (_endDate != null)
                    ListTile(
                      leading: const Icon(Icons.stop_circle_outlined),
                      title: const Text('Fim'),
                      trailing: Text(formatDateShort(_endDate!)),
                      onTap: () async {
                        final d = await _pickDate(_endDate!, first: _startDate);
                        if (d != null) setState(() => _endDate = d);
                      },
                    ),
                ],
              ),
            ),

            const SectionHeader('Lembretes e cor'),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: SwitchListTile(
                secondary: const Icon(Icons.notifications_active_rounded),
                title: const Text('Lembrar à hora de cada toma'),
                subtitle: notifications.isReady ? null : const Text('Disponível na app Android/iOS'),
                value: _reminders,
                onChanged: (v) => setState(() => _reminders = v),
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              children: [
                for (var i = 0; i < AppTheme.medicationColors.length; i++)
                  GestureDetector(
                    onTap: () => setState(() => _colorIndex = i),
                    child: CircleAvatar(
                      radius: 18,
                      backgroundColor: AppTheme.medicationColors[i],
                      child: _colorIndex == i ? const Icon(Icons.check_rounded, color: Colors.white, size: 20) : null,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'A cor ajuda a distinguir os medicamentos no plano diário.',
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(_isEditing ? 'Guardar alterações' : 'Adicionar medicamento'),
          ),
        ),
      ),
    );
  }
}
