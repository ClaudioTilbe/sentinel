CREATE PROCEDURE [security].[Role_Disable]
    @Id BIGINT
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
        WHERE [Id] = @Id;

        IF @IsSystem IS NULL
            THROW 54018, 'Role does not exist.', 1;

        IF @IsSystem = 1
            THROW 54020, 'System roles cannot be disabled.', 1;

        UPDATE [security].[Roles]
        SET
            [IsEnabled] = 0
        WHERE [Id] = @Id;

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