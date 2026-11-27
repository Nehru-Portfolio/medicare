import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../domain/health_reading.dart';
import '../../shared/widgets.dart';
import '../../state/providers.dart';

Future<void> showAddReadingSheet(BuildContext context, ReadingType type) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => AddReadingSheet(initialType: type),
  );
}

/// Registo manual de uma medição.
class AddReadingSheet extends ConsumerStatefulWidget {
  const AddReadingSheet({super.key, required this.initialType});

  final ReadingType initialType;

  @override
  ConsumerState<AddReadingSheet> createState() => _AddReadingSheetState();
}

class _AddReadingSheetState extends ConsumerState<AddReadingSheet> {
  final _formKey = GlobalKey<FormState>();
  final _value = TextEditingController();
  final _secondary = TextEditingController();
  final _note = TextEditingController();
  late ReadingType _type = widget.initialType;
  DateTime _measuredAt = DateTime.now();

  /// Limites plausíveis (evita erros de digitação).
  static const _limits = {
    ReadingType.bloodPressure: (min: 60.0, max: 250.0),
    ReadingType.glucose: (min: 20.0, max: 600.0),
    ReadingType.heartRate: (min: 25.0, max: 220.0),
    ReadingType.weight: (min: 2.0, max: 300.0),
  };

  @override
  void dispose() {
    _value.dispose();
    _secondary.dispose();
    _note.dispose();
    super.dispose();
  }

  double? _parse(String text) => double.tryParse(text.trim().replaceAll(',', '.'));

  String? _validate(String? text, ({double min, double max}) limit) {
    final v = _parse(text ?? '');
    if (v == null) return 'Valor inválido';
    if (v < limit.min || v > limit.max) {
      return 'Entre ${formatNumber(limit.min, decimals: 0)} e ${formatNumber(limit.max, decimals: 0)}';
    }
    return null;
  }

  Future<void> _pickDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _measuredAt,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_measuredAt));
    if (time == null) return;
    final picked = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    setState(() => _measuredAt = picked.isAfter(DateTime.now()) ? DateTime.now() : picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final reading = HealthReading(
      id: const Uuid().v4(),
      type: _type,
      value: _parse(_value.text)!,
      secondary: _type == ReadingType.bloodPressure ? _parse(_secondary.text) : null,
      measuredAt: _measuredAt,
      note: _note.text.trim(),
    );
    await ref.read(readingsProvider.notifier).upsert(reading);
    if (!mounted) return;
    final status = classifyReading(reading, heightCm: ref.read(profileProvider).effectiveHeightCm);
    Navigator.pop(context);
    showMessage(context, 'Medição registada · ${status.label}');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final limit = _limits[_type]!;
    final numeric = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))];

    return Padding(
      padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + MediaQuery.viewInsetsOf(context).bottom),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Nova medição', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final t in ReadingType.values)
                  ChoiceChip(
                    avatar: Icon(t.icon, size: 18),
                    label: Text(t.label),
                    selected: _type == t,
                    onSelected: (_) => setState(() => _type = t),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            if (_type == ReadingType.bloodPressure)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _value,
                      autofocus: true,
                      keyboardType: TextInputType.number,
                      inputFormatters: numeric,
                      decoration: const InputDecoration(labelText: 'Sistólica', suffixText: 'mmHg'),
                      validator: (v) => _validate(v, limit),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _secondary,
                      keyboardType: TextInputType.number,
                      inputFormatters: numeric,
                      decoration: const InputDecoration(labelText: 'Diastólica', suffixText: 'mmHg'),
                      validator: (v) {
                        final error = _validate(v, (min: 30, max: 150));
                        if (error != null) return error;
                        final sys = _parse(_value.text);
                        if (sys != null && _parse(v!)! >= sys) return 'Menor que a sistólica';
                        return null;
                      },
                    ),
                  ),
                ],
              )
            else
              TextFormField(
                key: ValueKey(_type),
                controller: _value,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: numeric,
                decoration: InputDecoration(labelText: _type.label, suffixText: _type.unit),
                validator: (v) => _validate(v, limit),
              ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _note,
              maxLength: 120,
              decoration: InputDecoration(
                labelText: 'Nota (opcional)',
                hintText: _type == ReadingType.glucose ? 'Ex.: em jejum' : 'Ex.: após caminhada',
              ),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.schedule_rounded),
              title: const Text('Data e hora'),
              trailing: Text('${formatRelativeDay(_measuredAt, DateTime.now())} · ${formatTime(_measuredAt)}'),
              onTap: _pickDateTime,
            ),
            const SizedBox(height: 8),
            FilledButton(onPressed: _save, child: const Text('Guardar medição')),
          ],
        ),
      ),
    );
  }
}
