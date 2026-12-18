CREATE TABLE [notifications].[Alerts]
(
    [Id] BIGINT IDENTITY(1,1) NOT NULL,
    [MonitoringEventId] BIGINT NOT NULL,
    [ActionOperationId] BIGINT NOT NULL,
    [MediaTypeId] BIGINT NOT NULL,
    [UserId] BIGINT NULL,
    [Destination] NVARCHAR(512) NOT NULL,
    [Subject] NVARCHAR(512) NULL,
    [Message] NVARCHAR(MAX) NOT NULL,

    [Status] INT NOT NULL
        CONSTRAINT [DF_Alerts_Status]
        DEFAULT (0),

    [AttemptCount] INT NOT NULL
        CONSTRAINT [DF_Alerts_AttemptCount]
        DEFAULT (0),

    [MaxAttempts] INT NOT NULL,
    [RetryIntervalSeconds] INT NOT NULL,

    [CreatedAtUtc] DATETIME2(7) NOT NULL
        CONSTRAINT [DF_Alerts_CreatedAtUtc]
        DEFAULT (SYSUTCDATETIME()),

    [ScheduledAtUtc] DATETIME2(7) NOT NULL,
    [NextAttemptAtUtc] DATETIME2(7) NULL,
    [LastAttemptAtUtc] DATETIME2(7) NULL,
    [SentAtUtc] DATETIME2(7) NULL,
    [CompletedAtUtc] DATETIME2(7) NULL,

    [LockToken] UNIQUEIDENTIFIER NULL,
    [LockedUntilUtc] DATETIME2(7) NULL,

    [ProviderMessageId] NVARCHAR(256) NULL,
    [LastError] NVARCHAR(2048) NULL,

    CONSTRAINT [PK_Alerts]
        PRIMARY KEY CLUSTERED ([Id]),

    CONSTRAINT [FK_Alerts_MonitoringEvents]
        FOREIGN KEY ([MonitoringEventId])
        REFERENCES [events].[MonitoringEvents] ([Id]),

    CONSTRAINT [FK_Alerts_ActionOperations]
        FOREIGN KEY ([ActionOperationId])
        REFERENCES [notifications].[ActionOperations] ([Id]),

    CONSTRAINT [FK_Alerts_MediaTypes]
        FOREIGN KEY ([MediaTypeId])
        REFERENCES [notifications].[MediaTypes] ([Id]),

    CONSTRAINT [FK_Alerts_Users]
        FOREIGN KEY ([UserId])
        REFERENCES [security].[Users] ([Id]),

    CONSTRAINT [UQ_Alerts_Event_Operation_Destination]
        UNIQUE NONCLUSTERED
        (
            [MonitoringEventId],
            [ActionOperationId],
            [Destination]
        ),

    CONSTRAINT [CK_Alerts_Destination]
        CHECK (LEN(TRIM([Destination])) > 0),

    CONSTRAINT [CK_Alerts_Message]
        CHECK (LEN(TRIM([Message])) > 0),

    CONSTRAINT [CK_Alerts_Status]
        CHECK ([Status] IN (0, 1, 2, 3, 4, 5)),

    CONSTRAINT [CK_Alerts_AttemptCount]
        CHECK (
            [AttemptCount] >= 0
            AND [AttemptCount] <= [MaxAttempts]
        ),

    CONSTRAINT [CK_Alerts_MaxAttempts]
        CHECK ([MaxAttempts] BETWEEN 1 AND 20),

    CONSTRAINT [CK_Alerts_RetryIntervalSeconds]
        CHECK ([RetryIntervalSeconds] > 0),

    CONSTRAINT [CK_Alerts_ScheduledAtUtc]
        CHECK ([ScheduledAtUtc] >= [CreatedAtUtc]),

    CONSTRAINT [CK_Alerts_NextAttemptAtUtc]
        CHECK (
            [NextAttemptAtUtc] IS NULL
            OR [NextAttemptAtUtc] >= [ScheduledAtUtc]
        ),

    CONSTRAINT [CK_Alerts_LastAttemptAtUtc]
        CHECK (
            [LastAttemptAtUtc] IS NULL
            OR [LastAttemptAtUtc] >= [ScheduledAtUtc]
        ),

    CONSTRAINT [CK_Alerts_CompletedAtUtc]
        CHECK (
            [CompletedAtUtc] IS NULL
            OR [CompletedAtUtc] >= [CreatedAtUtc]
        ),

    CONSTRAINT [CK_Alerts_LockConsistency]
        CHECK (
            (
                [Status] = 1
                AND [LockToken] IS NOT NULL
                AND [LockedUntilUtc] IS NOT NULL
            )
            OR
            (
                [Status] <> 1
                AND [LockToken] IS NULL
                AND [LockedUntilUtc] IS NULL
            )
        ),

    CONSTRAINT [CK_Alerts_CompletionConsistency]
        CHECK (
            (
                [Status] IN (2, 3, 5)
                AND [CompletedAtUtc] IS NOT NULL
            )
            OR
            (
                [Status] IN (0, 1, 4)
                AND [CompletedAtUtc] IS NULL
            )
        ),

    CONSTRAINT [CK_Alerts_SentConsistency]
        CHECK (
            (
                [Status] = 2
                AND [SentAtUtc] IS NOT NULL
                AND [LastAttemptAtUtc] IS NOT NULL
                AND [SentAtUtc] >= [LastAttemptAtUtc]
                AND [CompletedAtUtc] >= [SentAtUtc]
            )
            OR
            (
                [Status] <> 2
                AND [SentAtUtc] IS NULL
            )
        ),

    CONSTRAINT [CK_Alerts_RetryConsistency]
        CHECK (
            (
                [Status] = 4
                AND [NextAttemptAtUtc] IS NOT NULL
                AND [AttemptCount] > 0
                AND [AttemptCount] < [MaxAttempts]
            )
            OR
            (
                [Status] <> 4
                AND [NextAttemptAtUtc] IS NULL
            )
        )
);
GO

CREATE NONCLUSTERED INDEX [IX_Alerts_Pending]
    ON [notifications].[Alerts]
    (
        [ScheduledAtUtc],
        [Id]
    )
    INCLUDE ([MediaTypeId], [AttemptCount])
    WHERE [Status] = 0;
GO

CREATE NONCLUSTERED INDEX [IX_Alerts_RetryScheduled]
    ON [notifications].[Alerts]
    (
        [NextAttemptAtUtc],
        [Id]
    )
    INCLUDE ([MediaTypeId], [AttemptCount])
    WHERE [Status] = 4;
GO

CREATE NONCLUSTERED INDEX [IX_Alerts_Processing]
    ON [notifications].[Alerts]
    (
        [LockedUntilUtc],
        [Id]
    )
    WHERE [Status] = 1;
GO

CREATE NONCLUSTERED INDEX [IX_Alerts_MonitoringEventId]
    ON [notifications].[Alerts]
    (
        [MonitoringEventId],
        [CreatedAtUtc] DESC
    );
GO

CREATE NONCLUSTERED INDEX [IX_Alerts_ActionOperationId]
    ON [notifications].[Alerts] ([ActionOperationId]);
GO

CREATE NONCLUSTERED INDEX [IX_Alerts_MediaTypeId]
    ON [notifications].[Alerts] ([MediaTypeId]);
GO

CREATE NONCLUSTERED INDEX [IX_Alerts_UserId]
    ON [notifications].[Alerts]
    (
        [UserId],
        [CreatedAtUtc] DESC
    )
    WHERE [UserId] IS NOT NULL;
GO