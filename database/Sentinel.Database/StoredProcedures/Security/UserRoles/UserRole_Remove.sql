CREATE PROCEDURE [security].[UserRole_Remove]
    @UserId BIGINT,
    @RoleId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DELETE FROM [security].[UserRoles]
    WHERE
        [UserId] = @UserId
        AND [RoleId] = @RoleId;

    IF @@ROWCOUNT = 0
        THROW 54024, 'Role assignment does not exist.', 1;
END;
GO