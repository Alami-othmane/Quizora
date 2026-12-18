import '../../features/attempts/models/attempt_models.dart';
import '../../features/live/models/live_models.dart';

class AppRoutes {
  const AppRoutes._();

  static const welcome = 'welcome';
  static const home = 'home';
  static const library = 'library';
  static const live = 'live';
  static const activity = 'activity';
  static const studio = 'studio';
  static const auth = 'auth';
  static const attempt = 'attempt';
  static const liveRoom = 'live-room';
  static const editor = 'editor';
  static const aiQuiz = 'ai-quiz';
  static const assistance = 'assistance';
  static const groups = 'groups';
  static const groupDetail = 'group-detail';

  static const welcomePath = '/welcome';
  static const homePath = '/';
  static const libraryPath = '/library';
  static const livePath = '/live';
  static const activityPath = '/activity';
  static const studioPath = '/studio';
  static const authPath = '/auth';
  static const attemptPath = '/attempt';
  static const liveRoomPath = '/live/room';
  static const editorPath = '/studio/editor';
  static const aiQuizPath = '/studio/ai-quiz';
  static const assistancePath = '/studio/assistance';
  static const groupsPath = '/groups';
  static const groupDetailPath = '/groups/detail';
}

class AttemptRouteArgs {
  const AttemptRouteArgs({required this.initial, this.review = false});

  final AttemptView initial;
  final bool review;
}

class LiveRoomRouteArgs {
  const LiveRoomRouteArgs({required this.initial, this.demonstration = false});

  final LiveRoom initial;
  final bool demonstration;
}
