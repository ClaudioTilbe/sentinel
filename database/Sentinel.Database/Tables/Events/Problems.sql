CREATE TABLE [events].[Problems]
(
    [Id] BIGINT IDENTITY(1,1) NOT NULL,
    [TriggerId] BIGINT NOT NULL,
    [OpeningEventId] BIGINT NOT NULL,
    [RecoveryEventId] BIGINT NULL,
    [StartedAtUtc] DATETIME2(7) NOT NULL,
    [ResolvedAtUtc] DATETIME2(7) NULL,
    [Severity] INT NOT NULL,

    [IsAcknowledged] BIT NOT NULL
        CONSTRAINT [DF_Problems_IsAcknowledged]
        DEFAULT (0),

    CONSTRAINT [PK_Problems]
        PRIMARY KEY CLUSTERED ([Id]),

    CONSTRAINT [FK_Problems_Triggers]
        FOREIGN KEY ([TriggerId])
        REFERENCES [monitoring].[Triggers] ([Id]),

    CONSTRAINT [FK_Problems_OpeningEvent]
        FOREIGN KEY ([TriggerId], [OpeningEventId])
        REFERENCES [events].[MonitoringEvents] ([TriggerId], [Id]),

    CONSTRAINT [FK_Problems_RecoveryEvent]
        FOREIGN KEY ([TriggerId], [RecoveryEventId])
        REFERENCES [events].[MonitoringEvents] ([TriggerId], [Id]),

    CONSTRAINT [UQ_Problems_OpeningEventId]
        UNIQUE ([OpeningEventId]),

    CONSTRAINT [CK_Problems_Severity]
        CHECK ([Severity] IN (1, 2, 3, 4, 5)),

    CONSTRAINT [CK_Problems_ResolvedAtUtc]
        CHECK (
            [ResolvedAtUtc] IS NULL
            OR [ResolvedAtUtc] >= [StartedAtUtc]
        ),

    CONSTRAINT [CK_Problems_RecoveryConsistency]
        CHECK (
            (
                [RecoveryEventId] IS NULL
                AND [ResolvedAtUtc] IS NULL
            )
            OR
            (
                [RecoveryEventId] IS NOT NULL
                AND [ResolvedAtUtc] IS NOT NULL
            )
        ),

    CONSTRAINT [CK_Problems_DifferentEvents]
        CHECK (
            [RecoveryEventId] IS NULL
            OR [OpeningEventId] <> [RecoveryEventId]
        )
);
GO

CREATE UNIQUE NONCLUSTERED INDEX [UX_Problems_ActiveTrigger]
    ON [events].[Problems] ([TriggerId])
    WHERE [ResolvedAtUtc] IS NULL;
GO

CREATE UNIQUE NONCLUSTERED INDEX [UX_Problems_RecoveryEventId]
    ON [events].[Problems] ([RecoveryEventId])
    WHERE [RecoveryEventId] IS NOT NULL;
GO

CREATE NONCLUSTERED INDEX [IX_Problems_TriggerId_StartedAtUtc]
    ON [events].[Problems]
    (
        [TriggerId],
        [StartedAtUtc] DESC
    );
GO

CREATE NONCLUSTERED INDEX [IX_Problems_ActiveSeverity]
    ON [events].[Problems]
    (
        [Severity] DESC,
        [StartedAtUtc] DESC
    )
    INCLUDE
    (
        [TriggerId],
        [IsAcknowledged],
        [ResolvedAtUtc]
    )
    WHERE [ResolvedAtUtc] IS NULL;
GO