CREATE PROCEDURE [security].[RolePermission_Add]
    @RoleId BIGINT,
    @PermissionId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @IsSystem BIT;
    DECLARE @IsEnabled BIT;
    DECLARE @ExistingPermissionId BIGINT;
    DECLARE @OwnTransaction BIT = 0;

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        SELECT
            @IsSystem = [IsSystem],
            @IsEnabled = [IsEnabled]
        FROM [security].[Roles]
            WITH (UPDLOCK, HOLDLOCK)
        WHERE [Id] = @RoleId;

        IF @IsSystem IS NULL
            THROW 54018, 'Role does not exist.', 1;

        IF @IsSystem = 1
            THROW 54025, 'System role permissions cannot be modified.', 1;

        IF @IsEnabled = 0
            THROW 54022, 'Role is disabled.', 1;

        SELECT
            @ExistingPermissionId = [Id]
        FROM [security].[Permissions]
            WITH (HOLDLOCK)
        WHERE [Id] = @PermissionId;

        IF @ExistingPermissionId IS NULL
            THROW 54026, 'Permission does not exist.', 1;

        INSERT INTO [security].[RolePermissions]
        (
            [RoleId],
            [PermissionId]
        )
        VALUES
        (
            @RoleId,
            @PermissionId
        );

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

    END TRY
    BEGIN CATCH

        IF @OwnTransaction = 1
            AND XACT_STATE() <> 0
        BEGIN
            ROLLBACK TRANSACTION;
        END;

        IF ERROR_NUMBER() IN (2601, 2627)
            THROW 54027, 'Permission is already assigned to the role.', 1;

        THROW;

    END CATCH;
END;
GO