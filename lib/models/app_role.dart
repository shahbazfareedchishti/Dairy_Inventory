enum AppRole { owner, servant }

extension AppRoleLabel on AppRole {
  String get label {
    switch (this) {
      case AppRole.owner:
        return 'Owner';
      case AppRole.servant:
        return 'Servant';
    }
  }

  String get description {
    switch (this) {
      case AppRole.owner:
        return 'Can manage setup and view all reports.';
      case AppRole.servant:
        return 'Can submit daily feed and milk entries only.';
    }
  }
}
