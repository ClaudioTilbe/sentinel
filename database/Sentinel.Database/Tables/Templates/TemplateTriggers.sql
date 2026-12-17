CREATE TABLE [templates].[TemplateTriggers]
(
    [Id] BIGINT IDENTITY(1,1) NOT NULL,
    [TemplateId] BIGINT NOT NULL,
    [Name] NVARCHAR(256) NOT NULL,
    [Severity] INT NOT NULL,
    [Operator] INT NOT NULL,
    [Aggregation] INT NOT NULL,
    [Threshold] FLOAT(53) NOT NULL,
    [RecoveryThreshold] FLOAT(53) NULL,
    [EvaluationWindowSeconds] INT NULL,

    [IsEnabled] BIT NOT NULL
        CONSTRAINT [DF_TemplateTriggers_IsEnabled]
        DEFAULT (1),

    CONSTRAINT [PK_TemplateTriggers]
        PRIMARY KEY CLUSTERED ([Id]),

    CONSTRAINT [FK_TemplateTriggers_Templates]
        FOREIGN KEY ([TemplateId])
        REFERENCES [templates].[Templates] ([Id]),

    CONSTRAINT [UQ_TemplateTriggers_TemplateId_Id]
        UNIQUE ([TemplateId], [Id]),

    CONSTRAINT [CK_TemplateTriggers_Name]
        CHECK (LEN(TRIM([Name])) > 0),

    CONSTRAINT [CK_TemplateTriggers_Severity]
        CHECK ([Severity] IN (1, 2, 3, 4, 5)),

    CONSTRAINT [CK_TemplateTriggers_Operator]
        CHECK ([Operator] IN (1, 2, 3, 4, 5, 6)),

    CONSTRAINT [CK_TemplateTriggers_Aggregation]
        CHECK ([Aggregation] IN (1, 2, 3, 4)),

    CONSTRAINT [CK_TemplateTriggers_EvaluationWindowSeconds]
        CHECK (
            [EvaluationWindowSeconds] IS NULL
            OR [EvaluationWindowSeconds] > 0
        ),

    CONSTRAINT [CK_TemplateTriggers_AggregationWindow]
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