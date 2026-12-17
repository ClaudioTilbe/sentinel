CREATE TABLE [security].[Users]
(
    [Id] BIGINT IDENTITY(1,1) NOT NULL,
    [Username] NVARCHAR(128) NOT NULL,
    [Email] NVARCHAR(254) NOT NULL,
    [DisplayName] NVARCHAR(256) NOT NULL,
    [PasswordHash] NVARCHAR(512) NOT NULL,

    [IsEnabled] BIT NOT NULL
        CONSTRAINT [DF_Users_IsEnabled] DEFAULT (1),

    [FailedLoginAttempts] INT NOT NULL
        CONSTRAINT [DF_Users_FailedLoginAttempts] DEFAULT (0),

    [LockoutEndAtUtc] DATETIME2(7) NULL,
    [LastLoginAtUtc] DATETIME2(7) NULL,

    [CreatedAtUtc] DATETIME2(7) NOT NULL
        CONSTRAINT [DF_Users_CreatedAtUtc]
        DEFAULT (SYSUTCDATETIME()),

    [UpdatedAtUtc] DATETIME2(7) NULL,

    CONSTRAINT [PK_Users]
        PRIMARY KEY CLUSTERED ([Id]),

    CONSTRAINT [UQ_Users_Username]
        UNIQUE ([Username]),

    CONSTRAINT [UQ_Users_Email]
        UNIQUE ([Email]),

    CONSTRAINT [CK_Users_Username]
        CHECK (LEN(TRIM([Username])) > 0),

    CONSTRAINT [CK_Users_Email]
        CHECK (LEN(TRIM([Email])) > 0),

    CONSTRAINT [CK_Users_DisplayName]
        CHECK (LEN(TRIM([DisplayName])) > 0),

    CONSTRAINT [CK_Users_PasswordHash]
        CHECK (LEN(TRIM([PasswordHash])) > 0),

    CONSTRAINT [CK_Users_FailedLoginAttempts]
        CHECK ([FailedLoginAttempts] >= 0),

    CONSTRAINT [CK_Users_UpdatedAtUtc]
        CHECK (
            [UpdatedAtUtc] IS NULL
            OR [UpdatedAtUtc] >= [CreatedAtUtc]
        ),

    CONSTRAINT [CK_Users_LastLoginAtUtc]
        CHECK (
            [LastLoginAtUtc] IS NULL
            OR [LastLoginAtUtc] >= [CreatedAtUtc]
        )
);
GO