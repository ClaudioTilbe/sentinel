CREATE TABLE [notifications].[Actions]
(
    [Id] BIGINT IDENTITY(1,1) NOT NULL,
    [Name] NVARCHAR(128) NOT NULL,
    [Description] NVARCHAR(1024) NULL,
    [EventType] INT NOT NULL,

    [EvaluationMode] INT NOT NULL
        CONSTRAINT [DF_Actions_EvaluationMode]
        DEFAULT (1),

    [IsEnabled] BIT NOT NULL
        CONSTRAINT [DF_Actions_IsEnabled]
        DEFAULT (1),

    [CreatedAtUtc] DATETIME2(7) NOT NULL
        CONSTRAINT [DF_Actions_CreatedAtUtc]
        DEFAULT (SYSUTCDATETIME()),

    [UpdatedAtUtc] DATETIME2(7) NULL,

    CONSTRAINT [PK_Actions]
        PRIMARY KEY CLUSTERED ([Id]),

    CONSTRAINT [UQ_Actions_Name]
        UNIQUE ([Name]),

    CONSTRAINT [CK_Actions_Name]
        CHECK (LEN(TRIM([Name])) > 0),

    CONSTRAINT [CK_Actions_EventType]
        CHECK ([EventType] IN (1, 2)),

    CONSTRAINT [CK_Actions_EvaluationMode]
        CHECK ([EvaluationMode] IN (1, 2)),

    CONSTRAINT [CK_Actions_UpdatedAtUtc]
        CHECK (
            [UpdatedAtUtc] IS NULL
            OR [UpdatedAtUtc] >= [CreatedAtUtc]
        )
);
GO

CREATE NONCLUSTERED INDEX [IX_Actions_Enabled]
    ON [notifications].[Actions]
    (
        [EventType],
        [Id]
    )
    INCLUDE ([EvaluationMode])
    WHERE [IsEnabled] = 1;
GO