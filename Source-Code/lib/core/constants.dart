abstract final class AppConstants {
  static const appName = 'HackMatch';
  static const dbName = 'hackmatch.db';
  static const dbVersion = 3;

  static const tableStudents = 'students';
  static const tableHackathons = 'hackathons';
  static const tableTeams = 'teams';
  static const tableTeamMembers = 'team_members';
  static const tableTasks = 'tasks';
  static const tableSubmissionItems = 'submission_items';
  static const tablePastResults = 'past_results';

  static const List<String> requiredTables = [
    tableStudents,
    tableHackathons,
    tableTeams,
    tableTeamMembers,
    tableTasks,
    tableSubmissionItems,
    tablePastResults,
  ];

  static const List<String> skillCategories = [
    'Mobile',
    'Backend',
    'Frontend',
    'AI/ML',
    'Design',
    'Cloud',
    'Hardware',
    'Product/Pitch',
  ];

  static const List<String> roles = [
    'Mobile Developer',
    'Backend Engineer',
    'Frontend Developer',
    'AI/ML Engineer',
    'UI/UX Designer',
    'Cloud / DevOps',
    'Hardware / IoT',
    'Product & Pitch Lead',
  ];

  static const List<String> availabilityStatuses = [
    'available',
    'open_to_invites',
    'busy',
  ];

  static const List<String> hackathonModes = [
    'online',
    'in_person',
    'hybrid',
  ];

  static const List<String> registrationStatuses = [
    'none',
    'interested',
    'registered',
    'submitted',
  ];

  static const List<String> memberStatuses = [
    'member',
    'invited',
    'requested',
    'rejected',
    'cancelled',
  ];

  static const List<String> taskCategories = [
    'setup',
    'build',
    'design',
    'pitch',
    'submit',
  ];

  static const List<String> taskPriorities = [
    'low',
    'medium',
    'high',
  ];

  static const List<String> taskStatuses = [
    'todo',
    'in_progress',
    'done',
  ];

  static const List<String> submissionItemTypes = [
    'repo',
    'demo_video',
    'deck',
    'document',
    'link',
    'deployment',
  ];
}
