CREATE PROCEDURE [monitoring].[HostGroupMember_Remove]
    @HostId BIGINT,
    @HostGroupId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DELETE FROM [monitoring].[HostGroupMembers]
    WHERE [HostId] = @HostId
        AND [HostGroupId] = @HostGroupId;

    IF @@ROWCOUNT = 0
        THROW 51031, 'Host group membership not found.', 1;
END;
GO