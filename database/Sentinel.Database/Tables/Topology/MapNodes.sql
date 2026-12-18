CREATE TABLE [topology].[MapNodes]
(
    [Id] BIGINT IDENTITY(1,1) NOT NULL,
    [NetworkMapId] BIGINT NOT NULL,
    [HostId] BIGINT NULL,
    [HostGroupId] BIGINT NULL,
    [LinkedNetworkMapId] BIGINT NULL,
    [NodeType] INT NOT NULL,
    [Label] NVARCHAR(256) NULL,
    [IconKey] NVARCHAR(128) NULL,
    [AssetKey] NVARCHAR(512) NULL,

    [PositionX] DECIMAL(12,3) NOT NULL,
    [PositionY] DECIMAL(12,3) NOT NULL,

    [Width] DECIMAL(12,3) NOT NULL
        CONSTRAINT [DF_MapNodes_Width]
        DEFAULT (64),

    [Height] DECIMAL(12,3) NOT NULL
        CONSTRAINT [DF_MapNodes_Height]
        DEFAULT (64),

    [Rotation] DECIMAL(6,2) NOT NULL
        CONSTRAINT [DF_MapNodes_Rotation]
        DEFAULT (0),

    [ZIndex] INT NOT NULL
        CONSTRAINT [DF_MapNodes_ZIndex]
        DEFAULT (0),

    [StyleJson] NVARCHAR(MAX) NULL,

    [IsLocked] BIT NOT NULL
        CONSTRAINT [DF_MapNodes_IsLocked]
        DEFAULT (0),

    [IsVisible] BIT NOT NULL
        CONSTRAINT [DF_MapNodes_IsVisible]
        DEFAULT (1),

    [CreatedAtUtc] DATETIME2(7) NOT NULL
        CONSTRAINT [DF_MapNodes_CreatedAtUtc]
        DEFAULT (SYSUTCDATETIME()),

    [UpdatedAtUtc] DATETIME2(7) NULL,

    [RowVersion] ROWVERSION NOT NULL,

    CONSTRAINT [PK_MapNodes]
        PRIMARY KEY CLUSTERED ([Id]),

    CONSTRAINT [FK_MapNodes_NetworkMaps]
        FOREIGN KEY ([NetworkMapId])
        REFERENCES [topology].[NetworkMaps] ([Id]),

    CONSTRAINT [FK_MapNodes_Hosts]
        FOREIGN KEY ([HostId])
        REFERENCES [monitoring].[Hosts] ([Id]),

    CONSTRAINT [FK_MapNodes_HostGroups]
        FOREIGN KEY ([HostGroupId])
        REFERENCES [monitoring].[HostGroups] ([Id]),

    CONSTRAINT [FK_MapNodes_LinkedNetworkMaps]
        FOREIGN KEY ([LinkedNetworkMapId])
        REFERENCES [topology].[NetworkMaps] ([Id]),

    CONSTRAINT [UQ_MapNodes_NetworkMapId_Id]
        UNIQUE ([NetworkMapId], [Id]),

    CONSTRAINT [CK_MapNodes_NodeType]
        CHECK ([NodeType] IN (1, 2, 3, 4, 5)),

    CONSTRAINT [CK_MapNodes_Position]
        CHECK (
            [PositionX] >= 0
            AND [PositionY] >= 0
        ),

    CONSTRAINT [CK_MapNodes_Dimensions]
        CHECK (
            [Width] > 0
            AND [Height] > 0
        ),

    CONSTRAINT [CK_MapNodes_Rotation]
        CHECK (
            [Rotation] >= 0
            AND [Rotation] < 360
        ),

    CONSTRAINT [CK_MapNodes_ZIndex]
        CHECK ([ZIndex] >= 0),

    CONSTRAINT [CK_MapNodes_StyleJson]
        CHECK (
            [StyleJson] IS NULL
            OR ISJSON([StyleJson]) = 1
        ),

    CONSTRAINT [CK_MapNodes_LinkedMap]
        CHECK (
            [LinkedNetworkMapId] IS NULL
            OR [LinkedNetworkMapId] <> [NetworkMapId]
        ),

    CONSTRAINT [CK_MapNodes_TypeConsistency]
        CHECK (
            (
                [NodeType] = 1
                AND [HostId] IS NOT NULL
                AND [HostGroupId] IS NULL
                AND [LinkedNetworkMapId] IS NULL
            )
            OR
            (
                [NodeType] = 2
                AND [HostId] IS NULL
                AND [HostGroupId] IS NOT NULL
                AND [LinkedNetworkMapId] IS NULL
            )
            OR
            (
                [NodeType] = 3
                AND [HostId] IS NULL
                AND [HostGroupId] IS NULL
                AND [LinkedNetworkMapId] IS NOT NULL
            )
            OR
            (
                [NodeType] = 4
                AND [HostId] IS NULL
                AND [HostGroupId] IS NULL
                AND [LinkedNetworkMapId] IS NULL
                AND [Label] IS NOT NULL
                AND LEN(TRIM([Label])) > 0
            )
            OR
            (
                [NodeType] = 5
                AND [HostId] IS NULL
                AND [HostGroupId] IS NULL
                AND [LinkedNetworkMapId] IS NULL
                AND [AssetKey] IS NOT NULL
                AND LEN(TRIM([AssetKey])) > 0
            )
        ),

    CONSTRAINT [CK_MapNodes_UpdatedAtUtc]
        CHECK (
            [UpdatedAtUtc] IS NULL
            OR [UpdatedAtUtc] >= [CreatedAtUtc]
        )
);
GO

CREATE NONCLUSTERED INDEX [IX_MapNodes_NetworkMapId]
    ON [topology].[MapNodes]
    (
        [NetworkMapId],
        [ZIndex]
    );
GO

CREATE NONCLUSTERED INDEX [IX_MapNodes_HostId]
    ON [topology].[MapNodes] ([HostId])
    WHERE [HostId] IS NOT NULL;
GO

CREATE NONCLUSTERED INDEX [IX_MapNodes_HostGroupId]
    ON [topology].[MapNodes] ([HostGroupId])
    WHERE [HostGroupId] IS NOT NULL;
GO

CREATE NONCLUSTERED INDEX [IX_MapNodes_LinkedNetworkMapId]
    ON [topology].[MapNodes] ([LinkedNetworkMapId])
    WHERE [LinkedNetworkMapId] IS NOT NULL;
GO