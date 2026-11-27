import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formatters.dart';
import '../../domain/user_profile.dart';
import '../../shared/widgets.dart';
import '../../state/providers.dart';

/// Edição dos dados de saúde do perfil.
class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final UserProfile _initial = ref.read(profileProvider);
  late final _name = TextEditingController(text: _initial.name);
  late final _height = TextEditingController(
    text: _initial.heightCm > 0 ? formatNumber(_initial.heightCm, decimals: 0) : '',
  );
  late final _allergies = TextEditingController(text: _initial.allergies.join(', '));
  late final _conditions = TextEditingController(text: _initial.conditions.join(', '));
  late final _emergency = TextEditingController(text: _initial.emergencyContact);
  late DateTime? _birthDate = _initial.birthDate;
  late String _bloodType = _initial.bloodType;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_name, _height, _allergies, _conditions, _emergency]) {
      c.dispose();
    }
    super.dispose();
  }

  List<String> _splitList(String text) =>
      text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    final profile = _initial.copyWith(
      name: _name.text.trim(),
      birthDate: () => _birthDate,
      bloodType: _bloodType,
      heightCm: double.tryParse(_height.text.trim()) ?? 0,
      allergies: _splitList(_allergies.text),
      conditions: _splitList(_conditions.text),
      emergencyContact: _emergency.text.trim(),
    );
    setState(() => _saving = true);
    try {
      await ref.read(userDataServiceProvider).saveProfile(user.uid, profile);
      if (!mounted) return;
      Navigator.pop(context);
      showMessage(context, 'Perfil atualizado.');
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showMessage(context, 'Não foi possível guardar: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Editar perfil')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Nome'),
              validator: (v) => (v == null || v.trim().length < 2) ? 'Indique o nome' : null,
            ),
            const SizedBox(height: 12),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: ListTile(
                leading: const Icon(Icons.cake_outlined),
                title: const Text('Data de nascimento'),
                trailing: Text(_birthDate == null ? 'Escolher' : formatDateShort(_birthDate!)),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _birthDate ?? DateTime(1990),
                    firstDate: DateTime(1900),
                    lastDate: DateTime.now(),
                    initialDatePickerMode: DatePickerMode.year,
                  );
                  if (picked != null) setState(() => _birthDate = picked);
                },
              ),
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _bloodType.isEmpty ? null : _bloodType,
                    decoration: const InputDecoration(labelText: 'Tipo sanguíneo'),
                    items: [
                      for (final t in UserProfile.bloodTypes) DropdownMenuItem(value: t, child: Text(t)),
                    ],
                    onChanged: (v) => setState(() => _bloodType = v ?? ''),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _height,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(labelText: 'Altura', suffixText: 'cm'),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return null;
                      final h = double.tryParse(v.trim());
                      return (h == null || h < 50 || h > 250) ? 'Entre 50 e 250' : null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _allergies,
              decoration: const InputDecoration(labelText: 'Alergias', hintText: 'Separadas por vírgulas'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _conditions,
              decoration: const InputDecoration(labelText: 'Condições de saúde', hintText: 'Separadas por vírgulas'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _emergency,
              decoration: const InputDecoration(labelText: 'Contacto de emergência', hintText: 'Nome e relação'),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: FilledButton(onPressed: _saving ? null : _save, child: const Text('Guardar')),
        ),
      ),
    );
  }
}
