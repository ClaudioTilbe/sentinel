CREATE TABLE [events].[MonitoringEvents]
(
    [Id] BIGINT IDENTITY(1,1) NOT NULL,
    [TriggerId] BIGINT NOT NULL,
    [Type] INT NOT NULL,

    [OccurredAtUtc] DATETIME2(7) NOT NULL
        CONSTRAINT [DF_MonitoringEvents_OccurredAtUtc]
        DEFAULT (SYSUTCDATETIME()),

    [Message] NVARCHAR(2048) NOT NULL,

    CONSTRAINT [PK_MonitoringEvents]
        PRIMARY KEY CLUSTERED ([Id]),

    CONSTRAINT [FK_MonitoringEvents_Triggers]
        FOREIGN KEY ([TriggerId])
        REFERENCES [monitoring].[Triggers] ([Id]),

    CONSTRAINT [UQ_MonitoringEvents_TriggerId_Id]
        UNIQUE ([TriggerId], [Id]),

    CONSTRAINT [CK_MonitoringEvents_Type]
        CHECK ([Type] IN (1, 2)),

    CONSTRAINT [CK_MonitoringEvents_Message]
        CHECK (LEN(TRIM([Message])) > 0)
);
GO

CREATE NONCLUSTERED INDEX [IX_MonitoringEvents_TriggerId_OccurredAtUtc]
    ON [events].[MonitoringEvents]
    (
        [TriggerId],
        [OccurredAtUtc] DESC
    );
GO

CREATE NONCLUSTERED INDEX [IX_MonitoringEvents_OccurredAtUtc]
    ON [events].[MonitoringEvents] ([OccurredAtUtc] DESC)
    INCLUDE ([TriggerId], [Type]);
GO