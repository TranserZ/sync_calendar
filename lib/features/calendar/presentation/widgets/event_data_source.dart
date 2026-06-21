import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_calendar/calendar.dart';
import '../../../../data/models/event_model.dart';
import '../../../../data/models/category_model.dart';

class EventDataSource extends CalendarDataSource {
  List<CategoryModel> categories;

  EventDataSource(List<EventModel> events, this.categories) {
    appointments = events;
  }

  void updateData(List<EventModel> events, List<CategoryModel> cats) {
    appointments = events;
    categories = cats;
    notifyListeners(CalendarDataSourceAction.reset, events);
  }

  CategoryModel? _catFor(EventModel e) {
    try {
      return categories.firstWhere((c) => c.id == e.categoryId);
    } catch (_) {
      return null;
    }
  }

  @override
  DateTime getStartTime(int index) => (appointments![index] as EventModel).start;

  @override
  DateTime getEndTime(int index) => (appointments![index] as EventModel).end;

  @override
  String getSubject(int index) => (appointments![index] as EventModel).title;

  @override
  bool isAllDay(int index) => (appointments![index] as EventModel).isAllDay;

  @override
  Color getColor(int index) {
    final event = appointments![index] as EventModel;
    final cat = _catFor(event);
    return Color(cat?.colorValue ?? event.colorValue);
  }

  @override
  String? getNotes(int index) => (appointments![index] as EventModel).memo;
}
