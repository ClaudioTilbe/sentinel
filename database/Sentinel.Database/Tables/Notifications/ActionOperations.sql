CREATE TABLE [notifications].[ActionOperations]
(
    [Id] BIGINT IDENTITY(1,1) NOT NULL,
    [ActionId] BIGINT NOT NULL,
    [MediaTypeId] BIGINT NOT NULL,
    [UserId] BIGINT NULL,
    [Destination] NVARCHAR(512) NULL,
    [SubjectTemplate] NVARCHAR(512) NULL,
    [MessageTemplate] NVARCHAR(MAX) NOT NULL,

    [ExecutionOrder] INT NOT NULL
        CONSTRAINT [DF_ActionOperations_ExecutionOrder]
        DEFAULT (1),

    [DelaySeconds] INT NOT NULL
        CONSTRAINT [DF_ActionOperations_DelaySeconds]
        DEFAULT (0),

    [IsEnabled] BIT NOT NULL
        CONSTRAINT [DF_ActionOperations_IsEnabled]
        DEFAULT (1),

    CONSTRAINT [PK_ActionOperations]
        PRIMARY KEY CLUSTERED ([Id]),

    CONSTRAINT [FK_ActionOperations_Actions]
        FOREIGN KEY ([ActionId])
        REFERENCES [notifications].[Actions] ([Id]),

    CONSTRAINT [FK_ActionOperations_MediaTypes]
        FOREIGN KEY ([MediaTypeId])
        REFERENCES [notifications].[MediaTypes] ([Id]),

    CONSTRAINT [FK_ActionOperations_Users]
        FOREIGN KEY ([UserId])
        REFERENCES [security].[Users] ([Id]),

    CONSTRAINT [UQ_ActionOperations_ExecutionOrder]
        UNIQUE ([ActionId], [ExecutionOrder]),

    CONSTRAINT [CK_ActionOperations_ExecutionOrder]
        CHECK ([ExecutionOrder] > 0),

    CONSTRAINT [CK_ActionOperations_DelaySeconds]
        CHECK ([DelaySeconds] >= 0),

    CONSTRAINT [CK_ActionOperations_MessageTemplate]
        CHECK (LEN(TRIM([MessageTemplate])) > 0),

    CONSTRAINT [CK_ActionOperations_Destination]
        CHECK (
            (
                [UserId] IS NOT NULL
                AND [Destination] IS NULL
            )
            OR
            (
                [UserId] IS NULL
                AND [Destination] IS NOT NULL
                AND LEN(TRIM([Destination])) > 0
            )
        )
);
GO

CREATE NONCLUSTERED INDEX [IX_ActionOperations_Enabled]
    ON [notifications].[ActionOperations]
    (
        [ActionId],
        [ExecutionOrder]
    )
    WHERE [IsEnabled] = 1;
GO

CREATE NONCLUSTERED INDEX [IX_ActionOperations_MediaTypeId]
    ON [notifications].[ActionOperations] ([MediaTypeId]);
GO

CREATE NONCLUSTERED INDEX [IX_ActionOperations_UserId]
    ON [notifications].[ActionOperations] ([UserId])
    WHERE [UserId] IS NOT NULL;
GO