CREATE PROCEDURE [security].[RolePermission_Remove]
    @RoleId BIGINT,
    @PermissionId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @IsSystem BIT;
    DECLARE @OwnTransaction BIT = 0;

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        SELECT
            @IsSystem = [IsSystem]
        FROM [security].[Roles]
            WITH (UPDLOCK, HOLDLOCK)
        WHERE [Id] = @RoleId;

        IF @IsSystem IS NULL
            THROW 54018, 'Role does not exist.', 1;

        IF @IsSystem = 1
            THROW 54025, 'System role permissions cannot be modified.', 1;

        DELETE FROM [security].[RolePermissions]
        WHERE
            [RoleId] = @RoleId
            AND [PermissionId] = @PermissionId;

        IF @@ROWCOUNT = 0
            THROW 54028, 'Permission assignment does not exist.', 1;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

    END TRY
    BEGIN CATCH

        IF @OwnTransaction = 1
            AND XACT_STATE() <> 0
        BEGIN
            ROLLBACK TRANSACTION;
        END;

        THROW;

    END CATCH;
END;
GO