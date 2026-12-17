CREATE TABLE [monitoring].[HostGroupMembers]
(
    [HostId] BIGINT NOT NULL,
    [HostGroupId] BIGINT NOT NULL,

    CONSTRAINT [PK_HostGroupMembers]
        PRIMARY KEY CLUSTERED
        (
            [HostId],
            [HostGroupId]
        ),

    CONSTRAINT [FK_HostGroupMembers_Hosts]
        FOREIGN KEY ([HostId])
        REFERENCES [monitoring].[Hosts] ([Id]),

    CONSTRAINT [FK_HostGroupMembers_HostGroups]
        FOREIGN KEY ([HostGroupId])
        REFERENCES [monitoring].[HostGroups] ([Id])
);
GO

CREATE NONCLUSTERED INDEX
    [IX_HostGroupMembers_HostGroupId]
ON [monitoring].[HostGroupMembers]
(
    [HostGroupId],
    [HostId]
);