CREATE PROCEDURE [security].[UserRole_Add]
    @UserId BIGINT,
    @RoleId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @UserIsEnabled BIT;
    DECLARE @RoleIsEnabled BIT;
    DECLARE @OwnTransaction BIT = 0;

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        SELECT
            @UserIsEnabled = [IsEnabled]
        FROM [security].[Users]
            WITH (UPDLOCK, HOLDLOCK)
        WHERE [Id] = @UserId;

        IF @UserIsEnabled IS NULL
            THROW 54009, 'User does not exist.', 1;

        IF @UserIsEnabled = 0
            THROW 54012, 'User account is disabled.', 1;

        SELECT
            @RoleIsEnabled = [IsEnabled]
        FROM [security].[Roles]
            WITH (UPDLOCK, HOLDLOCK)
        WHERE [Id] = @RoleId;

        IF @RoleIsEnabled IS NULL
            THROW 54018, 'Role does not exist.', 1;

        IF @RoleIsEnabled = 0
            THROW 54022, 'Role is disabled.', 1;

        INSERT INTO [security].[UserRoles]
        (
            [UserId],
            [RoleId]
        )
        VALUES
        (
            @UserId,
            @RoleId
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
            THROW 54023, 'Role is already assigned to the user.', 1;

        THROW;

    END CATCH;
END;
GO