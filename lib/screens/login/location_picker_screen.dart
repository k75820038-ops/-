import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:library_app/providers/locale_provider.dart';
import 'package:library_app/theme/app_colors.dart';

class LocationPickerScreen extends StatefulWidget {
  final LocaleProvider localeProvider;

  const LocationPickerScreen({
    super.key,
    required this.localeProvider,
  });

  @override
  State<LocationPickerScreen> createState() =>
      _LocationPickerScreenState();
}

class _LocationPickerScreenState
    extends State<LocationPickerScreen> {

  final MapController mapController = MapController();

  // موقع افتراضي مبدئي: دمشق
  LatLng selectedLocation = const LatLng(33.5138, 36.2765);

  bool get isArabic => widget.localeProvider.isArabic;

  String _t(String en, String ar) => isArabic ? ar : en;

  void confirmLocation() {
    Navigator.pop(context, selectedLocation);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,

      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.white,
        elevation: 0,
        title: Text(
          _t('Delivery Location', 'موقع التوصيل'),
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),

      body: Stack(
        children: [

          // Map
          FlutterMap(
            mapController: mapController,

            options: MapOptions(
              initialCenter: selectedLocation,
              initialZoom: 15,
              onPositionChanged: (camera, hasGesture) {
                if (hasGesture) {
                  setState(() {
                    selectedLocation = camera.center;
                  });
                }
              },
            ),

            children: [

              TileLayer(
                urlTemplate:
                'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.library_app',
              ),

              RichAttributionWidget(
                attributions: [
                  TextSourceAttribution(
                    'OpenStreetMap contributors',
                    onTap: () {},
                  ),
                ],
              ),
            ],
          ),

          // Center Pin
          const Center(
            child: Padding(
              padding: EdgeInsets.only(bottom: 38),
              child: Icon(
                Icons.location_pin,
                color: AppColors.secondary,
                size: 55,
              ),
            ),
          ),

          // Bottom Information Card
          Positioned(
            left: 16,
            right: 16,
            bottom: 20,

            child: Container(
              padding: const EdgeInsets.all(22),

              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(22),

                border: Border.all(
                  color: AppColors.divider,
                  width: 1.5,
                ),

                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.2),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),

              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [

                  const Icon(
                    Icons.map_outlined,
                    size: 35,
                    color: AppColors.primary,
                  ),

                  const SizedBox(height: 10),

                  Text(
                    _t(
                      'Choose Your Delivery Location',
                      'اختر موقع التوصيل الخاص بك',
                    ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    _t(
                      'Move the map to place the pin '
                          'on your delivery address.',
                      'حرّك الخريطة لوضع المؤشر '
                          'على عنوان التوصيل الخاص بك.',
                    ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.5,
                      color: AppColors.greyText,
                    ),
                  ),

                  const SizedBox(height: 18),

                  SizedBox(
                    width: double.infinity,
                    height: 50,

                    child: ElevatedButton(
                      onPressed: confirmLocation,

                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.white,

                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),

                      child: Text(
                        _t(
                          'CONFIRM LOCATION',
                          'تأكيد الموقع',
                        ),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}