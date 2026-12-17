CREATE TABLE [security].[Credentials]
(
    [Id] BIGINT IDENTITY(1,1) NOT NULL,
    [Name] NVARCHAR(128) NOT NULL,
    [Description] NVARCHAR(1024) NULL,
    [CredentialType] INT NOT NULL,

    [EncryptedPayload] VARBINARY(MAX) NOT NULL,
    [EncryptionKeyId] NVARCHAR(128) NOT NULL,
    [EncryptionVersion] INT NOT NULL,

    [IsEnabled] BIT NOT NULL
        CONSTRAINT [DF_Credentials_IsEnabled] DEFAULT (1),

    [CreatedAtUtc] DATETIME2(7) NOT NULL
        CONSTRAINT [DF_Credentials_CreatedAtUtc]
        DEFAULT (SYSUTCDATETIME()),

    [UpdatedAtUtc] DATETIME2(7) NULL,

    CONSTRAINT [PK_Credentials]
        PRIMARY KEY CLUSTERED ([Id]),

    CONSTRAINT [UQ_Credentials_Name]
        UNIQUE ([Name]),

    CONSTRAINT [CK_Credentials_Name]
        CHECK (LEN(TRIM([Name])) > 0),

    CONSTRAINT [CK_Credentials_CredentialType]
        CHECK ([CredentialType] IN (1, 2, 3, 4, 5, 6, 7, 8)),

    CONSTRAINT [CK_Credentials_EncryptedPayload]
        CHECK (DATALENGTH([EncryptedPayload]) > 0),

    CONSTRAINT [CK_Credentials_EncryptionKeyId]
        CHECK (LEN(TRIM([EncryptionKeyId])) > 0),

    CONSTRAINT [CK_Credentials_EncryptionVersion]
        CHECK ([EncryptionVersion] > 0),

    CONSTRAINT [CK_Credentials_UpdatedAtUtc]
        CHECK (
            [UpdatedAtUtc] IS NULL
            OR [UpdatedAtUtc] >= [CreatedAtUtc]
        )
);
GO