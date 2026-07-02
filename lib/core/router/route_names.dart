/// Centralized route path constants consumed by [AppRouter] and by screens
/// that navigate with `context.go` / `context.push`.
class Routes {
  Routes._();

  static const String splash = '/splash';
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';
  static const String verifyEmail = '/verify-email';

  static const String home = '/';
  static const String categories = '/categories';
  static String categoryQuestions(String slug) => '/categories/$slug';
  static const String search = '/search';
  static const String messages = '/messages';
  static String chat(String conversationId) => '/messages/$conversationId';
  static const String profile = '/profile';
  static String userProfile(String userId) => '/profile/$userId';
  static const String editProfile = '/profile/edit';

  static const String newQuestion = '/questions/new';
  static String questionDetail(String id) => '/questions/$id';

  static const String notifications = '/notifications';
  static const String settings = '/settings';
  static const String leaderboard = '/leaderboard';

  static const String admin = '/admin';
  static const String adminUsers = '/admin/users';
  static const String adminReports = '/admin/reports';
  static const String adminCategories = '/admin/categories';
}
