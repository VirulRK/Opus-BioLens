import 'package:flutter/foundation.dart';

class ReportsFilterState extends ChangeNotifier {
  String _selectedFilter = 'All Reports';
  String _searchQuery = '';

  String get selectedFilter => _selectedFilter;
  String get searchQuery => _searchQuery;

  void setFilter(String filter) {
    _selectedFilter = filter;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void clearSearch() {
    _searchQuery = '';
    notifyListeners();
  }
}
