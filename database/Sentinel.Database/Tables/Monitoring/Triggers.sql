CREATE TABLE [monitoring].[Triggers]
(
    [Id] BIGINT IDENTITY(1,1) NOT NULL,
    [HostId] BIGINT NULL,
    [TemplateId] BIGINT NULL,
    [TemplateTriggerId] BIGINT NULL,
    [Name] NVARCHAR(256) NOT NULL,
    [Severity] INT NOT NULL,
    [Operator] INT NOT NULL,
    [Aggregation] INT NOT NULL,
    [Threshold] FLOAT(53) NOT NULL,
    [RecoveryThreshold] FLOAT(53) NULL,
    [EvaluationWindowSeconds] INT NULL,

    [IsEnabled] BIT NOT NULL
        CONSTRAINT [DF_Triggers_IsEnabled] DEFAULT (1),

    CONSTRAINT [PK_Triggers]
        PRIMARY KEY CLUSTERED ([Id]),

    CONSTRAINT [FK_Triggers_Hosts]
        FOREIGN KEY ([HostId])
        REFERENCES [monitoring].[Hosts] ([Id]),

    CONSTRAINT [FK_Triggers_HostTemplates]
        FOREIGN KEY ([HostId], [TemplateId])
        REFERENCES [templates].[HostTemplates]
        (
            [HostId],
            [TemplateId]
        ),

    CONSTRAINT [FK_Triggers_TemplateTriggers]
        FOREIGN KEY ([TemplateId], [TemplateTriggerId])
        REFERENCES [templates].[TemplateTriggers]
        (
            [TemplateId],
            [Id]
        ),

    CONSTRAINT [CK_Triggers_TemplateConsistency]
        CHECK (
            (
                [TemplateId] IS NULL
                AND [TemplateTriggerId] IS NULL
            )
            OR
            (
                [HostId] IS NOT NULL
                AND [TemplateId] IS NOT NULL
                AND [TemplateTriggerId] IS NOT NULL
            )
        ),

    CONSTRAINT [CK_Triggers_Name]
        CHECK (LEN(TRIM([Name])) > 0),

    CONSTRAINT [CK_Triggers_Severity]
        CHECK ([Severity] IN (1, 2, 3, 4, 5)),

    CONSTRAINT [CK_Triggers_Operator]
        CHECK ([Operator] IN (1, 2, 3, 4, 5, 6)),

    CONSTRAINT [CK_Triggers_Aggregation]
        CHECK ([Aggregation] IN (1, 2, 3, 4)),

    CONSTRAINT [CK_Triggers_EvaluationWindowSeconds]
        CHECK (
            [EvaluationWindowSeconds] IS NULL
            OR [EvaluationWindowSeconds] > 0
        ),

    CONSTRAINT [CK_Triggers_AggregationWindow]
        CHECK (
            (
                [Aggregation] = 1
                AND [EvaluationWindowSeconds] IS NULL
            )
            OR
            (
                [Aggregation] IN (2, 3, 4)
                AND [EvaluationWindowSeconds] IS NOT NULL
            )
        )
);
GO

CREATE NONCLUSTERED INDEX [IX_Triggers_Enabled]
    ON [monitoring].[Triggers] ([Id])
    WHERE [IsEnabled] = 1;
GO

CREATE NONCLUSTERED INDEX [IX_Triggers_HostId]
    ON [monitoring].[Triggers] ([HostId])
    WHERE [HostId] IS NOT NULL;
GO

CREATE UNIQUE NONCLUSTERED INDEX [UX_Triggers_HostId_TemplateTriggerId]
    ON [monitoring].[Triggers]
    (
        [HostId],
        [TemplateTriggerId]
    )
    WHERE [TemplateTriggerId] IS NOT NULL;
GO

CREATE NONCLUSTERED INDEX [IX_Triggers_TemplateTriggerId]
    ON [monitoring].[Triggers] ([TemplateTriggerId])
    INCLUDE ([HostId], [TemplateId])
    WHERE [TemplateTriggerId] IS NOT NULL;
GO