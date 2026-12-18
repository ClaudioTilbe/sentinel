CREATE PROCEDURE [monitoring].[HostGroup_Delete]
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF NOT EXISTS
    (
        SELECT 1
        FROM [monitoring].[HostGroups]
        WHERE [Id] = @Id
    )
        THROW 51024, 'Host group not found.', 1;

    IF EXISTS
    (
        SELECT 1
        FROM [monitoring].[HostGroupMembers]
        WHERE [HostGroupId] = @Id
    )
        THROW 51025, 'Host group contains one or more hosts.', 1;

    IF EXISTS
    (
        SELECT 1
        FROM [notifications].[ActionConditions]
        WHERE [HostGroupId] = @Id
    )
        THROW 51026, 'Host group is associated with notification conditions.', 1;

    IF EXISTS
    (
        SELECT 1
        FROM [topology].[MapNodes]
        WHERE [HostGroupId] = @Id
    )
        THROW 51027, 'Host group is associated with one or more map nodes.', 1;

    BEGIN TRY

        DELETE FROM [monitoring].[HostGroups]
        WHERE [Id] = @Id;

        IF @@ROWCOUNT = 0
            THROW 51024, 'Host group not found.', 1;

    END TRY
    BEGIN CATCH

        IF ERROR_NUMBER() = 547
            THROW 51028, 'Host group has dependent records and cannot be deleted.', 1;

        THROW;

    END CATCH;
END;
GO