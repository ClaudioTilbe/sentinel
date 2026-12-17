CREATE TABLE [security].[RolePermissions]
(
    [RoleId] BIGINT NOT NULL,
    [PermissionId] BIGINT NOT NULL,

    CONSTRAINT [PK_RolePermissions]
        PRIMARY KEY CLUSTERED ([RoleId], [PermissionId]),

    CONSTRAINT [FK_RolePermissions_Roles]
        FOREIGN KEY ([RoleId])
        REFERENCES [security].[Roles] ([Id]),

    CONSTRAINT [FK_RolePermissions_Permissions]
        FOREIGN KEY ([PermissionId])
        REFERENCES [security].[Permissions] ([Id])
);
GO

CREATE NONCLUSTERED INDEX [IX_RolePermissions_PermissionId]
    ON [security].[RolePermissions] ([PermissionId], [RoleId]);
GO