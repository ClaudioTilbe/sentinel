CREATE TABLE [monitoring].[Triggers]
(
    [Id] BIGINT IDENTITY(1,1) NOT NULL,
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
            ([Aggregation] = 1 AND [EvaluationWindowSeconds] IS NULL)
            OR
            ([Aggregation] IN (2, 3, 4)
                AND [EvaluationWindowSeconds] IS NOT NULL)
        )
);
GO

CREATE NONCLUSTERED INDEX [IX_Triggers_Enabled]
    ON [monitoring].[Triggers] ([Id])
    WHERE [IsEnabled] = 1;
GO