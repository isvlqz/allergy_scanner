import 'package:flutter/material.dart';
import 'package:allergy_scanner/services/storage_service.dart';
import 'package:allergy_scanner/models/user_allergies.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late AllergySettings _settings;
  late List<String> _selectedAllergies;
  bool _strictMode = false;
  bool _traceWarnings = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  void _loadSettings() {
    _settings = StorageService.getAllergies();
    _selectedAllergies = List.from(_settings.selectedAllergies);
    _strictMode = _settings.enableStrictMode;
    _traceWarnings = _settings.enableTraceWarnings;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis Alergias'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          TextButton(
            onPressed: _saveSettings,
            child: const Text(
              'Guardar',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Panel de configuración
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.blue.shade50,
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Modo estricto'),
                  subtitle: const Text('Alertar incluso con posibles trazas'),
                  value: _strictMode,
                  onChanged: (value) {
                    setState(() => _strictMode = value);
                  },
                ),
                SwitchListTile(
                  title: const Text('Advertencias de trazas'),
                  subtitle: const Text('Mostrar advertencias de "puede contener"'),
                  value: _traceWarnings,
                  onChanged: (value) {
                    setState(() => _traceWarnings = value);
                  },
                ),
              ],
            ),
          ),
          
          // Lista de alérgenos
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: UserAllergies.commonAllergens.length,
              itemBuilder: (context, index) {
                final allergy = UserAllergies.commonAllergens[index];
                final isSelected = _selectedAllergies.contains(allergy);
                
                return Card(
                  elevation: isSelected ? 4 : 1,
                  child: CheckboxListTile(
                    title: Text(
                      allergy,
                      style: TextStyle(
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        color: isSelected ? Colors.red : Colors.black,
                      ),
                    ),
                    subtitle: isSelected 
                        ? Text(
                            'Alertaré sobre: ${_getKeywords(allergy)}',
                            style: const TextStyle(fontSize: 12),
                          )
                        : null,
                    value: isSelected,
                    secondary: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isSelected ? Colors.red : Colors.green,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isSelected ? Icons.warning : Icons.check,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                    onChanged: (value) {
                      setState(() {
                        if (value == true) {
                          _selectedAllergies.add(allergy);
                        } else {
                          _selectedAllergies.remove(allergy);
                        }
                      });
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  String _getKeywords(String allergy) {
    final keywords = UserAllergies.allergenKeywords[allergy];
    if (keywords != null && keywords.isNotEmpty) {
      return keywords.take(3).join(', ') + '...';
    }
    return allergy;
  }

  Future<void> _saveSettings() async {
    final settings = AllergySettings(
      selectedAllergies: _selectedAllergies,
      enableStrictMode: _strictMode,
      enableTraceWarnings: _traceWarnings,
    );
    
    await StorageService.saveAllergies(settings);
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✅ ${_selectedAllergies.length} alergias guardadas'),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 2),
        ),
      );
      Navigator.pop(context);
    }
  }
}