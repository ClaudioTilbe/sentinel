CREATE PROCEDURE [monitoring].[HostGroupMember_Add]
    @HostId BIGINT,
    @HostGroupId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF NOT EXISTS
    (
        SELECT 1
        FROM [monitoring].[Hosts]
        WHERE [Id] = @HostId
    )
        THROW 51006, 'Host not found.', 1;

    IF NOT EXISTS
    (
        SELECT 1
        FROM [monitoring].[HostGroups]
        WHERE [Id] = @HostGroupId
    )
        THROW 51024, 'Host group not found.', 1;

    BEGIN TRY

        INSERT INTO [monitoring].[HostGroupMembers]
        (
            [HostId],
            [HostGroupId]
        )
        VALUES
        (
            @HostId,
            @HostGroupId
        );

    END TRY
    BEGIN CATCH

        IF ERROR_NUMBER() IN (2601, 2627)
            THROW 51029, 'Host already belongs to this group.', 1;

        IF ERROR_NUMBER() = 547
            THROW 51030, 'Host or host group reference is invalid.', 1;

        THROW;

    END CATCH;
END;
GO