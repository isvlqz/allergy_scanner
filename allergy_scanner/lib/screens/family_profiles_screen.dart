import 'package:flutter/material.dart';
import '../services/storage_service.dart';
import '../models/user_allergies.dart';

class FamilyProfilesScreen extends StatefulWidget {
  const FamilyProfilesScreen({super.key});

  @override
  State<FamilyProfilesScreen> createState() => _FamilyProfilesScreenState();
}

class _FamilyProfilesScreenState extends State<FamilyProfilesScreen> {
  List<FamilyProfile> _profiles = [];
  FamilyProfile? _currentProfile;

  @override
  void initState() {
    super.initState();
    _loadProfiles();
  }

  void _loadProfiles() {
    setState(() {
      _profiles = StorageService.getAllProfiles();
      _currentProfile = StorageService.getCurrentProfile();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Perfiles Familiares'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _showAddProfileDialog,
          ),
        ],
      ),
      body: _profiles.isEmpty
          ? _buildEmptyState()
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _profiles.length,
              itemBuilder: (context, index) {
                final profile = _profiles[index];
                final isActive = _currentProfile?.id == profile.id;
                
                return Card(
                  elevation: isActive ? 4 : 1,
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  child: Container(
                    decoration: isActive
                        ? BoxDecoration(
                            border: Border.all(color: Colors.green, width: 2),
                            borderRadius: BorderRadius.circular(4),
                          )
                        : null,
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: profile.color,
                        child: Text(
                          profile.avatarEmoji ?? '👤',
                          style: const TextStyle(fontSize: 20),
                        ),
                      ),
                      title: Text(
                        profile.name,
                        style: TextStyle(
                          fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${profile.selectedAllergies.length} alergias'),
                          Wrap(
                            spacing: 4,
                            children: profile.selectedAllergies.take(3).map((a) => Chip(
                              label: Text(a),
                              backgroundColor: Colors.red.shade50,
                              labelStyle: const TextStyle(fontSize: 10),
                              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            )).toList(),
                          ),
                        ],
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (isActive)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.green,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Text(
                                'ACTIVO',
                                style: TextStyle(color: Colors.white, fontSize: 10),
                              ),
                            ),
                          IconButton(
                            icon: const Icon(Icons.edit, size: 20),
                            onPressed: () => _editProfile(profile),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, size: 20),
                            onPressed: () => _deleteProfile(profile),
                          ),
                        ],
                      ),
                      onTap: () => _activateProfile(profile),
                    ),
                  ),
                );
              },
            ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.family_restroom, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'No hay perfiles familiares',
            style: TextStyle(fontSize: 18, color: Colors.grey[600]),
          ),
          const SizedBox(height: 8),
          Text(
            'Crea perfiles para diferentes miembros de la familia',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey[500]),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _showAddProfileDialog,
            icon: const Icon(Icons.add),
            label: const Text('Crear primer perfil'),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(200, 50),
            ),
          ),
        ],
      ),
    );
  }

  void _showAddProfileDialog() {
    final nameController = TextEditingController();
    List<String> selectedAllergies = [];
    bool strictMode = false; // CORREGIDO: strictMode (no restrictMode)
    bool traceWarnings = true;
    String selectedEmoji = '👤';
    
    final emojis = ['👤', '👨', '👩', '👧', '👦', '👶', '👵', '👴'];
    
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Nuevo perfil'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Selector de emoji
                Wrap(
                  spacing: 8,
                  children: emojis.map((emoji) => GestureDetector(
                    onTap: () => setState(() => selectedEmoji = emoji),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: selectedEmoji == emoji ? Colors.blue : Colors.grey[200],
                        shape: BoxShape.circle,
                      ),
                      child: Text(emoji, style: const TextStyle(fontSize: 24)),
                    ),
                  )).toList(),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Nombre',
                    hintText: 'Ej: Mamá, Papá, Hijo...',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Configuración:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                SwitchListTile(
                  title: const Text('Modo estricto'),
                  subtitle: const Text('Alertar sobre posibles trazas'),
                  value: strictMode,
                  onChanged: (value) => setState(() => strictMode = value),
                ),
                SwitchListTile(
                  title: const Text('Advertencias de trazas'),
                  subtitle: const Text('Mostrar "puede contener"'),
                  value: traceWarnings,
                  onChanged: (value) => setState(() => traceWarnings = value),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Selecciona alergias:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Container(
                  constraints: const BoxConstraints(maxHeight: 200),
                  child: ListView(
                    shrinkWrap: true,
                    children: UserAllergies.commonAllergens.map((allergy) => CheckboxListTile(
                      title: Text(allergy),
                      value: selectedAllergies.contains(allergy),
                      onChanged: (value) {
                        setState(() {
                          if (value == true) {
                            selectedAllergies.add(allergy);
                          } else {
                            selectedAllergies.remove(allergy);
                          }
                        });
                      },
                    )).toList(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () {
                if (nameController.text.isNotEmpty) {
                  final newProfile = FamilyProfile(
                    id: DateTime.now().millisecondsSinceEpoch.toString(),
                    name: nameController.text,
                    selectedAllergies: selectedAllergies,
                    enableStrictMode: strictMode, // CORREGIDO: enableStrictMode (no enableRestrictMode)
                    enableTraceWarnings: traceWarnings,
                    color: Colors.primaries[selectedAllergies.length % Colors.primaries.length],
                    avatarEmoji: selectedEmoji,
                  );
                  StorageService.saveFamilyProfile(newProfile);
                  _loadProfiles();
                  Navigator.pop(ctx);
                }
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
  }

  void _editProfile(FamilyProfile profile) {
    // Similar a agregar pero con datos precargados
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Funcionalidad en desarrollo')),
    );
  }

  void _deleteProfile(FamilyProfile profile) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Eliminar perfil?'),
        content: Text('Se eliminará el perfil de ${profile.name} y todo su historial. ¿Estás seguro?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await StorageService.deleteProfile(profile.id);
      _loadProfiles();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Perfil de ${profile.name} eliminado')),
      );
    }
  }

  void _activateProfile(FamilyProfile profile) async {
    await StorageService.setCurrentProfile(profile.id);
    setState(() {
      _currentProfile = profile;
    });
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Perfil activado: ${profile.name}'),
        backgroundColor: Colors.green,
      ),
    );
  }
}