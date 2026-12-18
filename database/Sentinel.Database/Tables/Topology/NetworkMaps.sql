CREATE TABLE [topology].[NetworkMaps]
(
    [Id] BIGINT IDENTITY(1,1) NOT NULL,
    [CreatedByUserId] BIGINT NULL,
    [Name] NVARCHAR(128) NOT NULL,
    [Description] NVARCHAR(1024) NULL,

    [Width] INT NOT NULL
        CONSTRAINT [DF_NetworkMaps_Width]
        DEFAULT (1920),

    [Height] INT NOT NULL
        CONSTRAINT [DF_NetworkMaps_Height]
        DEFAULT (1080),

    [BackgroundColor] NVARCHAR(32) NULL,
    [BackgroundAssetKey] NVARCHAR(512) NULL,

    [GridSize] INT NOT NULL
        CONSTRAINT [DF_NetworkMaps_GridSize]
        DEFAULT (20),

    [ShowGrid] BIT NOT NULL
        CONSTRAINT [DF_NetworkMaps_ShowGrid]
        DEFAULT (1),

    [SnapToGrid] BIT NOT NULL
        CONSTRAINT [DF_NetworkMaps_SnapToGrid]
        DEFAULT (1),

    [IsEnabled] BIT NOT NULL
        CONSTRAINT [DF_NetworkMaps_IsEnabled]
        DEFAULT (1),

    [CreatedAtUtc] DATETIME2(7) NOT NULL
        CONSTRAINT [DF_NetworkMaps_CreatedAtUtc]
        DEFAULT (SYSUTCDATETIME()),

    [UpdatedAtUtc] DATETIME2(7) NULL,

    [RowVersion] ROWVERSION NOT NULL,

    CONSTRAINT [PK_NetworkMaps]
        PRIMARY KEY CLUSTERED ([Id]),

    CONSTRAINT [FK_NetworkMaps_Users]
        FOREIGN KEY ([CreatedByUserId])
        REFERENCES [security].[Users] ([Id]),

    CONSTRAINT [UQ_NetworkMaps_Name]
        UNIQUE ([Name]),

    CONSTRAINT [CK_NetworkMaps_Name]
        CHECK (LEN(TRIM([Name])) > 0),

    CONSTRAINT [CK_NetworkMaps_Width]
        CHECK ([Width] BETWEEN 100 AND 100000),

    CONSTRAINT [CK_NetworkMaps_Height]
        CHECK ([Height] BETWEEN 100 AND 100000),

    CONSTRAINT [CK_NetworkMaps_GridSize]
        CHECK ([GridSize] BETWEEN 1 AND 1000),

    CONSTRAINT [CK_NetworkMaps_UpdatedAtUtc]
        CHECK (
            [UpdatedAtUtc] IS NULL
            OR [UpdatedAtUtc] >= [CreatedAtUtc]
        )
);
GO

CREATE NONCLUSTERED INDEX [IX_NetworkMaps_CreatedByUserId]
    ON [topology].[NetworkMaps] ([CreatedByUserId])
    WHERE [CreatedByUserId] IS NOT NULL;
GO