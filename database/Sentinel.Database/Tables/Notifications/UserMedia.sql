CREATE TABLE [notifications].[UserMedia]
(
    [Id] BIGINT IDENTITY(1,1) NOT NULL,
    [UserId] BIGINT NOT NULL,
    [MediaTypeId] BIGINT NOT NULL,
    [Destination] NVARCHAR(512) NOT NULL,

    [MinimumSeverity] INT NOT NULL
        CONSTRAINT [DF_UserMedia_MinimumSeverity]
        DEFAULT (1),

    [IsEnabled] BIT NOT NULL
        CONSTRAINT [DF_UserMedia_IsEnabled]
        DEFAULT (1),

    [CreatedAtUtc] DATETIME2(7) NOT NULL
        CONSTRAINT [DF_UserMedia_CreatedAtUtc]
        DEFAULT (SYSUTCDATETIME()),

    CONSTRAINT [PK_UserMedia]
        PRIMARY KEY CLUSTERED ([Id]),

    CONSTRAINT [FK_UserMedia_Users]
        FOREIGN KEY ([UserId])
        REFERENCES [security].[Users] ([Id]),

    CONSTRAINT [FK_UserMedia_MediaTypes]
        FOREIGN KEY ([MediaTypeId])
        REFERENCES [notifications].[MediaTypes] ([Id]),

    CONSTRAINT [UQ_UserMedia_Destination]
        UNIQUE ([UserId], [MediaTypeId], [Destination]),

    CONSTRAINT [CK_UserMedia_Destination]
        CHECK (LEN(TRIM([Destination])) > 0),

    CONSTRAINT [CK_UserMedia_MinimumSeverity]
        CHECK ([MinimumSeverity] IN (1, 2, 3, 4, 5))
);
GO

CREATE NONCLUSTERED INDEX [IX_UserMedia_UserId_Enabled]
    ON [notifications].[UserMedia]
    (
        [UserId],
        [MediaTypeId]
    )
    INCLUDE ([MinimumSeverity], [Destination])
    WHERE [IsEnabled] = 1;
GO

CREATE NONCLUSTERED INDEX [IX_UserMedia_MediaTypeId]
    ON [notifications].[UserMedia] ([MediaTypeId]);
GO