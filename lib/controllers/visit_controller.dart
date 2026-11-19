import '../models/visit_model.dart';

class VisitController {
  VisitController({required String representativeName})
    : visit = VisitModel(
        customerName: 'ABC Pharma',
        address: '123 Health Street, Cairo, Egypt',
        visitTime: 'Today, 10:00 AM',
        representativeName: representativeName,
      );

  final VisitModel visit;
  final Set<String> _selectedProducts = {};
  DateTime? _startedAt;
  DateTime? _endedAt;
  int feedbackRating = 0;
  String notes = '';
  bool reportSubmitted = false;

  bool get isLocationVerified => true;

  List<String> get selectedProducts => List.unmodifiable(_selectedProducts);

  Duration get elapsedDuration {
    if (_startedAt == null) return Duration.zero;
    return (_endedAt ?? DateTime.now()).difference(_startedAt!);
  }

  void startVisit() {
    _startedAt = DateTime.now();
    _endedAt = null;
    _selectedProducts.clear();
    feedbackRating = 0;
    notes = '';
    reportSubmitted = false;
  }

  void endVisit() {
    _endedAt ??= DateTime.now();
  }

  void toggleProduct(String product, bool selected) {
    if (selected) {
      _selectedProducts.add(product);
    } else {
      _selectedProducts.remove(product);
    }
  }

  bool submitReport() {
    if (_selectedProducts.isEmpty || feedbackRating == 0) return false;
    reportSubmitted = true;
    return true;
  }
}
