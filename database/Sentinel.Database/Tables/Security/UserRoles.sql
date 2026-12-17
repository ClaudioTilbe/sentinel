CREATE TABLE [security].[UserRoles]
(
    [UserId] BIGINT NOT NULL,
    [RoleId] BIGINT NOT NULL,

    [AssignedAtUtc] DATETIME2(7) NOT NULL
        CONSTRAINT [DF_UserRoles_AssignedAtUtc]
        DEFAULT (SYSUTCDATETIME()),

    CONSTRAINT [PK_UserRoles]
        PRIMARY KEY CLUSTERED ([UserId], [RoleId]),

    CONSTRAINT [FK_UserRoles_Users]
        FOREIGN KEY ([UserId])
        REFERENCES [security].[Users] ([Id]),

    CONSTRAINT [FK_UserRoles_Roles]
        FOREIGN KEY ([RoleId])
        REFERENCES [security].[Roles] ([Id])
);
GO

CREATE NONCLUSTERED INDEX [IX_UserRoles_RoleId]
    ON [security].[UserRoles] ([RoleId], [UserId]);
GO