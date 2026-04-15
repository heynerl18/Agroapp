import 'package:agroapp/models/auth/app_user.dart';
import 'package:agroapp/services/firebase_storage_service.dart';
import 'package:agroapp/utils/image_utils.dart';
import 'package:flutter/material.dart';

class ProducersPage extends StatefulWidget {
  const ProducersPage({super.key});

  @override
  State<ProducersPage> createState() => _ProducersPageState();
}

class _ProducersPageState extends State<ProducersPage> {
  final TextEditingController _searchController = TextEditingController();

  List<AppUser> _allProducers = [];
  List<AppUser> _filteredProducers = [];

  @override
  void initState() {
    super.initState();
    _loadProducers();
    _searchController.addListener(_filterProducers);
  }

  Future<void> _loadProducers() async {
    final producers = await FirebaseStorageService.getAllProducers();
    setState(() {
    _allProducers = producers;
    _filteredProducers = List.from(_allProducers);
    });
  }

  @override
  void dispose() {
    _searchController.removeListener(_filterProducers);
    _searchController.dispose();
    super.dispose();
  }

  void _filterProducers() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      if(query.isEmpty){
        _filteredProducers = List.from(_allProducers);
      }else{
        _filteredProducers = _allProducers.where((producer) {
          return producer.name.toLowerCase().contains(query) ||
              producer.address.toLowerCase().contains(query);
        }).toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Barra de búsqueda de Productores
          TextField(
            controller: _searchController, // Asigna el controlador
            decoration: InputDecoration(
              hintText: 'Buscar productor...',
              hintStyle: const TextStyle(color: Colors.grey),
              prefixIcon: const Icon(Icons.search, color: Colors.grey),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                icon: const Icon(Icons.clear, color: Colors.grey),
                onPressed: () {
                  _searchController.clear();
                  _filterProducers(); // Volver a filtrar para mostrar todo
                },
              )
                  : null,
              filled: true,
              fillColor: Colors.grey[800],
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8.0),
                borderSide: BorderSide.none,
              ),
            ),
            style: const TextStyle(color: Colors.white),
          ),
          const SizedBox(height: 16),
          // Lista de todos los productores (filtrada)
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _filteredProducers.length, // Usa la lista filtrada
            itemBuilder: (context, index) {
              final producer = _filteredProducers[index];
              return Card(
                color: Colors.grey[850],
                margin: const EdgeInsets.only(bottom: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10.0),
                ),
                child: InkWell(
                  onTap: () {
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Row(
                      children: [
                        CircleAvatar(
                            backgroundColor: const Color(0xFF8DA43D),
                            backgroundImage: producer.imageUrl.isNotEmpty
                                ? ImageUtils.getImage(producer.imageUrl)
                                : null,
                            child: producer.imageUrl.isEmpty
                                ? Text(producer.name[0], style: const TextStyle(color: Colors.white))
                                : null
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              producer.name,
                              style: const TextStyle(color: Colors.white, fontSize: 16),
                            ),
                            Text(
                              producer.address,
                              style: const TextStyle(color: Colors.grey, fontSize: 12),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}