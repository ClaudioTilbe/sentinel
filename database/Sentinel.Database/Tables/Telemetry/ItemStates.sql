CREATE TABLE [telemetry].[ItemStates]
(
    [ItemId] BIGINT NOT NULL,
    [LastValue] FLOAT(53) NULL,
    [LastCheckAtUtc] DATETIME2(7) NULL,
    [LastSuccessAtUtc] DATETIME2(7) NULL,

    [Status] INT NOT NULL
        CONSTRAINT [DF_ItemStates_Status] DEFAULT (0),

    [ConsecutiveFailures] INT NOT NULL
        CONSTRAINT [DF_ItemStates_ConsecutiveFailures] DEFAULT (0),

    [LastError] NVARCHAR(2048) NULL,

    CONSTRAINT [PK_ItemStates]
        PRIMARY KEY CLUSTERED ([ItemId]),

    CONSTRAINT [FK_ItemStates_Items]
        FOREIGN KEY ([ItemId])
        REFERENCES [monitoring].[Items] ([Id]),

    CONSTRAINT [CK_ItemStates_Status]
        CHECK ([Status] IN (0, 1, 2, 3)),

    CONSTRAINT [CK_ItemStates_ConsecutiveFailures]
        CHECK ([ConsecutiveFailures] >= 0),

    CONSTRAINT [CK_ItemStates_LastSuccessAtUtc]
        CHECK (
            [LastSuccessAtUtc] IS NULL
            OR (
                [LastCheckAtUtc] IS NOT NULL
                AND [LastSuccessAtUtc] <= [LastCheckAtUtc]
            )
        )
);
GO

CREATE NONCLUSTERED INDEX [IX_ItemStates_Status]
    ON [telemetry].[ItemStates] ([Status], [ItemId]);
GO