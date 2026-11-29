// Where the garden feature's destinations sit and what they show
// (docs/architecture.md, Navigation).
import '../../core/navigation/screen_route.dart';
import '../day/day_destinations.dart';
import '../reminders/domain/calendar.dart';
import 'garden_destinations.dart';
import 'presentation/garden_page.dart';
import 'presentation/gardens_page.dart';

final List<ScreenRoute> gardenScreens = [
  ScreenRoute<GardenDestination>(
    path: 'garden',
    parent: TodayDestination,
    decode: (_) => const GardenDestination(),
    build: (_) => const GardenPage(),
  ),
  ScreenRoute<GardensDestination>(
    path: 'gardens',
    parent: GardenDestination,
    decode: (_) => const GardensDestination(),
    build: (_) => const GardensPage(),
  ),
  ScreenRoute<PastGardenDestination>(
    path: ':month',
    parent: GardensDestination,
    decode: (v) => PastGardenDestination(LocalDate.parse(v['month']!)),
    encode: (d) => {'month': '${d.month}'},
    build: (d) => GardenPage(month: d.month),
  ),
];
