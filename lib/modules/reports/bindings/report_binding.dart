import 'package:get/get.dart';

import '../../../data/repositories/report_repository.dart';
import '../../../data/services/report_pdf_service.dart';
import '../controllers/report_controller.dart';

/// Binding GetX untuk modul Laporan InventoryPro.
class ReportBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<ReportRepository>()) {
      Get.lazyPut<ReportRepository>(() => ReportRepository(), fenix: true);
    }
    if (!Get.isRegistered<ReportPdfService>()) {
      Get.lazyPut<ReportPdfService>(() => ReportPdfService(), fenix: true);
    }
    if (!Get.isRegistered<ReportController>()) {
      Get.lazyPut<ReportController>(
        () => ReportController(
          repository: Get.find<ReportRepository>(),
          pdfService: Get.find<ReportPdfService>(),
        ),
        fenix: true,
      );
    }
  }
}
