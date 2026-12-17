CREATE TABLE [monitoring].[HostInterfaces]
(
    [Id] BIGINT IDENTITY(1,1) NOT NULL,
    [HostId] BIGINT NOT NULL,
    [CredentialId] BIGINT NULL,
    [Address] NVARCHAR(255) NOT NULL,
    [Port] INT NULL,
    [InterfaceType] INT NOT NULL,

    [IsPrimary] BIT NOT NULL
        CONSTRAINT [DF_HostInterfaces_IsPrimary] DEFAULT (0),

    CONSTRAINT [PK_HostInterfaces]
        PRIMARY KEY CLUSTERED ([Id]),

    CONSTRAINT [FK_HostInterfaces_Hosts]
        FOREIGN KEY ([HostId])
        REFERENCES [monitoring].[Hosts] ([Id]),

    CONSTRAINT [FK_HostInterfaces_Credentials]
        FOREIGN KEY ([CredentialId])
        REFERENCES [security].[Credentials] ([Id]),

    CONSTRAINT [UQ_HostInterfaces_HostId_Id]
        UNIQUE ([HostId], [Id]),

    CONSTRAINT [CK_HostInterfaces_Address]
        CHECK (LEN(TRIM([Address])) > 0),

    CONSTRAINT [CK_HostInterfaces_InterfaceType]
        CHECK ([InterfaceType] IN (1, 2, 3, 4, 5)),

    CONSTRAINT [CK_HostInterfaces_Port]
        CHECK ([Port] IS NULL OR [Port] BETWEEN 1 AND 65535),

    CONSTRAINT [CK_HostInterfaces_IcmpPort]
        CHECK ([InterfaceType] <> 1 OR [Port] IS NULL),

    CONSTRAINT [CK_HostInterfaces_IcmpCredential]
        CHECK ([InterfaceType] <> 1 OR [CredentialId] IS NULL)
);
GO

CREATE UNIQUE NONCLUSTERED INDEX [UX_HostInterfaces_Primary]
    ON [monitoring].[HostInterfaces] ([HostId], [InterfaceType])
    WHERE [IsPrimary] = 1;
GO

CREATE NONCLUSTERED INDEX [IX_HostInterfaces_CredentialId]
    ON [monitoring].[HostInterfaces] ([CredentialId])
    WHERE [CredentialId] IS NOT NULL;
GO