// 내장 지오코딩 api를 이용한 목적지 검색 위젯


import 'package:geocoding/geocoding.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';

const int numLocation = 4; // 목록에 보여줄 목적지 수

class SearchPlaceItem {
  final String title;
  final LatLng latlng;

  SearchPlaceItem({required this.title, required this.latlng});
}

class SearchingDestinationWidget extends StatefulWidget {
  final ValueChanged<LatLng>? onLocationSelected;
  const SearchingDestinationWidget({super.key, this.onLocationSelected});

  @override
  State<SearchingDestinationWidget> createState() => _SearchingDestinationWidgetState();
}

class _SearchingDestinationWidgetState extends State<SearchingDestinationWidget> {
  final TextEditingController _searchController = TextEditingController();

  List<SearchPlaceItem> _searchResults = []; // 검색 결과
  LatLng? _selectedLatLng; // 사용자가 선택한 좌표
  bool _isLoading = false;
  String? _errorMessage;

  Future<void> _searchDestination(String query) async {
    final trimmedQuery = query.trim();
    if (trimmedQuery.isEmpty) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _searchResults = [];
    });

    try {
      final locations = await locationFromAddress(trimmedQuery);
      if(!mounted) return;

      final topLocations = locations.take(numLocation).toList();
      List<SearchPlaceItem> tempResults = [];

      for (var loc in topLocations) {
        String displayTitle = '${loc.latitude.toStringAsFixed(5)}, ${loc.longitude.toStringAsFixed(5)}';

        try {
          List<Placemark> placemarks =
            await placemarkFromCoordinates(loc.latitude, loc.longitude);
          
          if (placemarks.isNotEmpty) {
            final p = placemarks.first;
            final addressParts = [
              p.administrativeArea,
              p.locality,
              p.subLocality,
              p.thoroughfare,
              p.subThoroughfare,
            ].where((part) => part != null && part.isNotEmpty).toList();

            if(addressParts.isNotEmpty) {
              displayTitle = addressParts.join(' ');
            }

          }
        }
        catch (_) {

        }

        tempResults.add(
          SearchPlaceItem(
            title: displayTitle,
            latlng: LatLng(loc.latitude, loc.longitude))
        );
      }

      setState(() {
        _searchResults = tempResults;
        if (tempResults.isEmpty) {
          _errorMessage = "검색 결과가 없습니다.";
        }
      });
    }
    catch (e) {
      setState(() {
        _errorMessage = "주소를 찾을 수 없습니다.";
      });
    }
    finally {
      if(mounted) {
      setState(() {
        _isLoading = false;
      });
    }
    }
  }

  void _selectItem(SearchPlaceItem item) {
    setState(() {
      _selectedLatLng = item.latlng;
      _searchController.text = item.title;
      _searchResults = [];
    });

    widget.onLocationSelected?.call(item.latlng);
    FocusScope.of(context).unfocus();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // 검색창
        TextField(
          controller: _searchController,
          textInputAction: TextInputAction.search,
          onSubmitted: _searchDestination,
          decoration: InputDecoration(
            hintText: '목적지 주소를 입력하세요',
            border: const OutlineInputBorder(),
            suffixIcon: IconButton(
              onPressed: () => _searchDestination(_searchController.text),
              icon: const Icon(Icons.search))
          ),
        ),

        // 로딩 표시
        if (_isLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Center(child: CircularProgressIndicator()),
          ),
        
        // 에러 메세지
        if (_errorMessage != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _errorMessage!,
              style: const TextStyle(color: Colors.red, fontSize: 13),
            )
          ),
        
        // 검색 결과 리스트
        if (_searchResults.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 4),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade300),
              borderRadius: BorderRadius.circular(8),
              color: Colors.white,
            ),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _searchResults.length,
              separatorBuilder: (_, _) => const Divider(height: 1,),
              itemBuilder: (context, index){
                final item = _searchResults[index];
                return ListTile(
                  leading: const Icon(Icons.location_on_outlined),
                  title: Text(
                    item.title,
                    style: const TextStyle(fontSize: 14),
                  ),
                  subtitle: Text(
                    '${item.latlng.latitude.toStringAsFixed(5)}, ${item.latlng.longitude.toStringAsFixed(5)}',
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  onTap: () => _selectItem(item),
                );
              },
            ),
          ),
      ],
    );
  }
}