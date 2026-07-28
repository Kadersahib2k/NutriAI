import 'package:flutter/material.dart';
import '../app/theme/app_colors.dart';
import '../services/offline_sync_service.dart';

class ScannerErrorHandler {
  ScannerErrorHandler._();

  /// 1. Handle Camera Permission Denied Error
  static void showCameraPermissionDeniedDialog(
    BuildContext context, {
    required VoidCallback onSearchManually,
  }) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.cardDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        icon: const Icon(Icons.no_photography_rounded, color: Colors.orangeAccent, size: 48),
        title: const Text(
          'Camera Access Denied',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        content: const Text(
          'Camera access is required to scan barcodes and recognize food with AI Vision.\n\nPlease grant camera permission in system settings or use manual search.',
          style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              onSearchManually();
            },
            child: const Text('Search Manually', style: TextStyle(color: Colors.white70)),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(context);
              // Open Settings prompt in app
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Please enable Camera permissions in app settings'),
                  backgroundColor: AppColors.primary,
                ),
              );
            },
            icon: const Icon(Icons.settings, size: 16),
            label: const Text('Open Settings'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  /// 2. Handle Barcode Not Found Error
  static void showBarcodeNotFoundDialog(
    BuildContext context,
    String barcode, {
    required VoidCallback onManualBarcode,
    required VoidCallback onSearchCatalog,
  }) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.cardDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        icon: const Icon(Icons.search_off_rounded, color: AppColors.error, size: 48),
        title: const Text(
          'Barcode Not Found',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        content: Text(
          'No nutritional details were found for barcode \'$barcode\' in Open Food Facts or local catalog.\n\nYou can search food manually or enter details.',
          style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              onManualBarcode();
            },
            child: const Text('Try Another Code', style: TextStyle(color: Colors.white70)),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(context);
              onSearchCatalog();
            },
            icon: const Icon(Icons.search, size: 16),
            label: const Text('Search Catalog'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  /// 3. Handle AI Detection Failure Error
  static void showAiDetectionFailureDialog(
    BuildContext context, {
    required VoidCallback onRetake,
    required VoidCallback onGalleryPick,
    required VoidCallback onSearchCatalog,
  }) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.cardDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        icon: const Icon(Icons.auto_awesome_mosaic_rounded, color: Colors.purpleAccent, size: 48),
        title: const Text(
          'AI Food Recognition Failed',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        content: const Text(
          'AI Vision was unable to identify food items in this photo.\n\nPlease make sure the food is clearly visible in center frame without extreme shadows.',
          style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              onGalleryPick();
            },
            child: const Text('Pick Gallery', style: TextStyle(color: Colors.white70)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              onSearchCatalog();
            },
            child: const Text('Search Catalog', style: TextStyle(color: Colors.white70)),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(context);
              onRetake();
            },
            icon: const Icon(Icons.camera_alt, size: 16),
            label: const Text('Retake Photo'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.purpleAccent,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  /// 4. Handle Poor Image Quality Error (Blurry / Dark)
  static void showPoorImageQualityDialog(
    BuildContext context, {
    required VoidCallback onRetakeWithFlash,
  }) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.cardDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        icon: const Icon(Icons.center_focus_weak_rounded, color: Colors.amber, size: 48),
        title: const Text(
          'Poor Image Quality',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'The captured image is too dark, blurry, or out of focus for high-confidence AI recognition.',
              style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.4),
            ),
            SizedBox(height: 12),
            Text(
              'Tips for better AI results:\n• Turn on camera flash or increase room lighting\n• Keep hand steady to reduce motion blur\n• Focus closely on dish items',
              style: TextStyle(color: Colors.amberAccent, fontSize: 12, height: 1.4),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(context);
              onRetakeWithFlash();
            },
            icon: const Icon(Icons.flash_on, size: 16),
            label: const Text('Retake with Flash'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.amber[700],
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  /// 5. Handle Firestore Sync Failure Notice
  static void showFirestoreSyncErrorSnackBar(BuildContext context, {required String uid}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.error,
        duration: const Duration(seconds: 4),
        content: const Row(
          children: [
            Icon(Icons.cloud_off_rounded, color: Colors.white, size: 20),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Cloud Sync Warning: Failed to sync with server. Saved locally on device.',
                style: TextStyle(fontSize: 12, color: Colors.white),
              ),
            ),
          ],
        ),
        action: SnackBarAction(
          label: 'Retry Sync',
          textColor: Colors.amber,
          onPressed: () {
            OfflineSyncService.processPendingQueue(uid);
          },
        ),
      ),
    );
  }

  /// 6. Handle Offline State Notice
  static void showOfflineStateSnackBar(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        backgroundColor: Colors.blueGrey,
        duration: Duration(seconds: 3),
        content: Row(
          children: [
            Icon(Icons.wifi_off_rounded, color: Colors.white, size: 20),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Offline Mode: Using local database. Logs will sync automatically when back online.',
                style: TextStyle(fontSize: 12, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
