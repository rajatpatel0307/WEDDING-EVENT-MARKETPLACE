IF OBJECT_ID('dbo.PushDevices') IS NULL
BEGIN
  CREATE TABLE dbo.PushDevices (
    RegistrationId uniqueidentifier NOT NULL PRIMARY KEY,
    UserId uniqueidentifier NOT NULL REFERENCES dbo.Users(UserId),
    SessionId uniqueidentifier NOT NULL REFERENCES dbo.AuthSessions(id),
    Token nvarchar(2048) NOT NULL,
    TokenHash char(64) NOT NULL UNIQUE,
    Platform varchar(10) NOT NULL CHECK (Platform IN ('android','ios')),
    IsActive bit NOT NULL DEFAULT 1,
    CreatedAt datetime2 NOT NULL DEFAULT SYSUTCDATETIME(),
    UpdatedAt datetime2 NOT NULL DEFAULT SYSUTCDATETIME()
  );
  CREATE INDEX IX_PushDevices_User ON dbo.PushDevices(UserId,IsActive);
END;
IF OBJECT_ID('dbo.PushDeliveries') IS NULL
BEGIN
  CREATE TABLE dbo.PushDeliveries (
    NotificationId uniqueidentifier NOT NULL REFERENCES dbo.Notifications(NotificationId),
    RegistrationId uniqueidentifier NOT NULL REFERENCES dbo.PushDevices(RegistrationId),
    Status varchar(12) NOT NULL DEFAULT 'Pending',
    Attempts int NOT NULL DEFAULT 0,
    NextAttemptAt datetime2 NULL,
    LeaseUntil datetime2 NULL,
    PRIMARY KEY(NotificationId,RegistrationId)
  );
END;
