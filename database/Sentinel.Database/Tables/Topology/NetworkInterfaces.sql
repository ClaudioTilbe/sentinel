CREATE TABLE [topology].[NetworkInterfaces]
(
    [Id] BIGINT IDENTITY(1,1) NOT NULL,
    [HostId] BIGINT NOT NULL,
    [InterfaceIndex] INT NULL,
    [Name] NVARCHAR(255) NOT NULL,
    [Alias] NVARCHAR(255) NULL,
    [Description] NVARCHAR(1024) NULL,
    [InterfaceType] INT NOT NULL,
    [MacAddress] NVARCHAR(17) NULL,
    [Mtu] INT NULL,
    [SpeedBps] BIGINT NULL,

    [AdministrativeStatus] INT NOT NULL
        CONSTRAINT [DF_NetworkInterfaces_AdministrativeStatus]
        DEFAULT (0),

    [OperationalStatus] INT NOT NULL
        CONSTRAINT [DF_NetworkInterfaces_OperationalStatus]
        DEFAULT (0),

    [IsDiscovered] BIT NOT NULL
        CONSTRAINT [DF_NetworkInterfaces_IsDiscovered]
        DEFAULT (0),

    [IsEnabled] BIT NOT NULL
        CONSTRAINT [DF_NetworkInterfaces_IsEnabled]
        DEFAULT (1),

    [LastSeenAtUtc] DATETIME2(7) NULL,
    [LastStatusChangeAtUtc] DATETIME2(7) NULL,

    [CreatedAtUtc] DATETIME2(7) NOT NULL
        CONSTRAINT [DF_NetworkInterfaces_CreatedAtUtc]
        DEFAULT (SYSUTCDATETIME()),

    [UpdatedAtUtc] DATETIME2(7) NULL,

    CONSTRAINT [PK_NetworkInterfaces]
        PRIMARY KEY CLUSTERED ([Id]),

    CONSTRAINT [FK_NetworkInterfaces_Hosts]
        FOREIGN KEY ([HostId])
        REFERENCES [monitoring].[Hosts] ([Id]),

    CONSTRAINT [UQ_NetworkInterfaces_HostId_Id]
        UNIQUE ([HostId], [Id]),

    CONSTRAINT [UQ_NetworkInterfaces_HostId_Name]
        UNIQUE ([HostId], [Name]),

    CONSTRAINT [CK_NetworkInterfaces_Name]
        CHECK (LEN(TRIM([Name])) > 0),

    CONSTRAINT [CK_NetworkInterfaces_InterfaceIndex]
        CHECK (
            [InterfaceIndex] IS NULL
            OR [InterfaceIndex] > 0
        ),

    CONSTRAINT [CK_NetworkInterfaces_InterfaceType]
        CHECK ([InterfaceType] IN (0, 1, 2, 3, 4, 5, 6, 7)),

    CONSTRAINT [CK_NetworkInterfaces_Mtu]
        CHECK (
            [Mtu] IS NULL
            OR [Mtu] > 0
        ),

    CONSTRAINT [CK_NetworkInterfaces_SpeedBps]
        CHECK (
            [SpeedBps] IS NULL
            OR [SpeedBps] >= 0
        ),

    CONSTRAINT [CK_NetworkInterfaces_AdministrativeStatus]
        CHECK ([AdministrativeStatus] IN (0, 1, 2, 3)),

    CONSTRAINT [CK_NetworkInterfaces_OperationalStatus]
        CHECK ([OperationalStatus] IN (0, 1, 2, 3, 4, 5, 6, 7)),

    CONSTRAINT [CK_NetworkInterfaces_UpdatedAtUtc]
        CHECK (
            [UpdatedAtUtc] IS NULL
            OR [UpdatedAtUtc] >= [CreatedAtUtc]
        )
);
GO

CREATE UNIQUE NONCLUSTERED INDEX [UX_NetworkInterfaces_HostId_InterfaceIndex]
    ON [topology].[NetworkInterfaces]
    (
        [HostId],
        [InterfaceIndex]
    )
    WHERE [InterfaceIndex] IS NOT NULL;
GO

CREATE NONCLUSTERED INDEX [IX_NetworkInterfaces_OperationalStatus]
    ON [topology].[NetworkInterfaces]
    (
        [HostId],
        [OperationalStatus]
    )
    WHERE [IsEnabled] = 1;
GO

CREATE NONCLUSTERED INDEX [IX_NetworkInterfaces_MacAddress]
    ON [topology].[NetworkInterfaces] ([MacAddress])
    WHERE [MacAddress] IS NOT NULL;
GO