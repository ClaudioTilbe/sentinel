CREATE TABLE [topology].[MapLinks]
(
    [Id] BIGINT IDENTITY(1,1) NOT NULL,
    [NetworkMapId] BIGINT NOT NULL,
    [SourceNodeId] BIGINT NOT NULL,
    [TargetNodeId] BIGINT NOT NULL,
    [SourceNetworkInterfaceId] BIGINT NULL,
    [TargetNetworkInterfaceId] BIGINT NULL,
    [TriggerId] BIGINT NULL,
    [Label] NVARCHAR(256) NULL,
    [LinkType] INT NOT NULL,

    [LineStyle] INT NOT NULL
        CONSTRAINT [DF_MapLinks_LineStyle]
        DEFAULT (1),

    [LineWidth] DECIMAL(6,2) NOT NULL
        CONSTRAINT [DF_MapLinks_LineWidth]
        DEFAULT (2),

    [LineColor] NVARCHAR(32) NULL,
    [ProblemColor] NVARCHAR(32) NULL,
    [CapacityBps] BIGINT NULL,
    [StyleJson] NVARCHAR(MAX) NULL,

    [IsDiscovered] BIT NOT NULL
        CONSTRAINT [DF_MapLinks_IsDiscovered]
        DEFAULT (0),

    [IsVisible] BIT NOT NULL
        CONSTRAINT [DF_MapLinks_IsVisible]
        DEFAULT (1),

    [CreatedAtUtc] DATETIME2(7) NOT NULL
        CONSTRAINT [DF_MapLinks_CreatedAtUtc]
        DEFAULT (SYSUTCDATETIME()),

    [UpdatedAtUtc] DATETIME2(7) NULL,

    [RowVersion] ROWVERSION NOT NULL,

    CONSTRAINT [PK_MapLinks]
        PRIMARY KEY CLUSTERED ([Id]),

    CONSTRAINT [FK_MapLinks_NetworkMaps]
        FOREIGN KEY ([NetworkMapId])
        REFERENCES [topology].[NetworkMaps] ([Id]),

    CONSTRAINT [FK_MapLinks_SourceNode]
        FOREIGN KEY ([NetworkMapId], [SourceNodeId])
        REFERENCES [topology].[MapNodes]
        (
            [NetworkMapId],
            [Id]
        ),

    CONSTRAINT [FK_MapLinks_TargetNode]
        FOREIGN KEY ([NetworkMapId], [TargetNodeId])
        REFERENCES [topology].[MapNodes]
        (
            [NetworkMapId],
            [Id]
        ),

    CONSTRAINT [FK_MapLinks_SourceNetworkInterface]
        FOREIGN KEY ([SourceNetworkInterfaceId])
        REFERENCES [topology].[NetworkInterfaces] ([Id]),

    CONSTRAINT [FK_MapLinks_TargetNetworkInterface]
        FOREIGN KEY ([TargetNetworkInterfaceId])
        REFERENCES [topology].[NetworkInterfaces] ([Id]),

    CONSTRAINT [FK_MapLinks_Triggers]
        FOREIGN KEY ([TriggerId])
        REFERENCES [monitoring].[Triggers] ([Id]),

    CONSTRAINT [CK_MapLinks_DifferentNodes]
        CHECK ([SourceNodeId] <> [TargetNodeId]),

    CONSTRAINT [CK_MapLinks_DifferentInterfaces]
        CHECK (
            [SourceNetworkInterfaceId] IS NULL
            OR [TargetNetworkInterfaceId] IS NULL
            OR [SourceNetworkInterfaceId]
                <> [TargetNetworkInterfaceId]
        ),

    CONSTRAINT [CK_MapLinks_LinkType]
        CHECK ([LinkType] IN (1, 2, 3, 4, 5, 6)),

    CONSTRAINT [CK_MapLinks_LineStyle]
        CHECK ([LineStyle] IN (1, 2, 3)),

    CONSTRAINT [CK_MapLinks_LineWidth]
        CHECK ([LineWidth] BETWEEN 0.1 AND 100),

    CONSTRAINT [CK_MapLinks_CapacityBps]
        CHECK (
            [CapacityBps] IS NULL
            OR [CapacityBps] > 0
        ),

    CONSTRAINT [CK_MapLinks_StyleJson]
        CHECK (
            [StyleJson] IS NULL
            OR ISJSON([StyleJson]) = 1
        ),

    CONSTRAINT [CK_MapLinks_UpdatedAtUtc]
        CHECK (
            [UpdatedAtUtc] IS NULL
            OR [UpdatedAtUtc] >= [CreatedAtUtc]
        )
);
GO

CREATE NONCLUSTERED INDEX [IX_MapLinks_NetworkMapId]
    ON [topology].[MapLinks] ([NetworkMapId]);
GO

CREATE NONCLUSTERED INDEX [IX_MapLinks_SourceNodeId]
    ON [topology].[MapLinks]
    (
        [SourceNodeId],
        [NetworkMapId]
    );
GO

CREATE NONCLUSTERED INDEX [IX_MapLinks_TargetNodeId]
    ON [topology].[MapLinks]
    (
        [TargetNodeId],
        [NetworkMapId]
    );
GO

CREATE NONCLUSTERED INDEX [IX_MapLinks_SourceNetworkInterfaceId]
    ON [topology].[MapLinks] ([SourceNetworkInterfaceId])
    WHERE [SourceNetworkInterfaceId] IS NOT NULL;
GO

CREATE NONCLUSTERED INDEX [IX_MapLinks_TargetNetworkInterfaceId]
    ON [topology].[MapLinks] ([TargetNetworkInterfaceId])
    WHERE [TargetNetworkInterfaceId] IS NOT NULL;
GO

CREATE NONCLUSTERED INDEX [IX_MapLinks_TriggerId]
    ON [topology].[MapLinks] ([TriggerId])
    WHERE [TriggerId] IS NOT NULL;
GO