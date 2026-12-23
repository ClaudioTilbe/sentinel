CREATE PROCEDURE [security].[Role_Update]
    @Id BIGINT,
    @Name NVARCHAR(128),
    @Description NVARCHAR(1024) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @Name = NULLIF(TRIM(@Name), N'');
    SET @Description = NULLIF(TRIM(@Description), N'');

    IF @Name IS NULL
        THROW 54016, 'Role name is required.', 1;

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
            THROW 54019, 'System roles cannot be modified.', 1;

        UPDATE [security].[Roles]
        SET
            [Name] = @Name,
            [Description] = @Description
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

        IF ERROR_NUMBER() IN (2601, 2627)
            THROW 54017, 'Role name already exists.', 1;

        THROW;

    END CATCH;
END;
GO