CREATE TABLE [telemetry].[TriggerStates]
(
    [TriggerId] BIGINT NOT NULL,

    [Status] INT NOT NULL
        CONSTRAINT [DF_TriggerStates_Status] DEFAULT (0),

    [LastEvaluationAtUtc] DATETIME2(7) NULL,
    [LastChangeAtUtc] DATETIME2(7) NULL,

    CONSTRAINT [PK_TriggerStates]
        PRIMARY KEY CLUSTERED ([TriggerId]),

    CONSTRAINT [FK_TriggerStates_Triggers]
        FOREIGN KEY ([TriggerId])
        REFERENCES [monitoring].[Triggers] ([Id]),

    CONSTRAINT [CK_TriggerStates_Status]
        CHECK ([Status] IN (0, 1, 2)),

    CONSTRAINT [CK_TriggerStates_LastChangeAtUtc]
        CHECK (
            [LastChangeAtUtc] IS NULL
            OR (
                [LastEvaluationAtUtc] IS NOT NULL
                AND [LastChangeAtUtc] <= [LastEvaluationAtUtc]
            )
        )
);
GO

CREATE NONCLUSTERED INDEX [IX_TriggerStates_Status]
    ON [telemetry].[TriggerStates] ([Status], [TriggerId]);
GO