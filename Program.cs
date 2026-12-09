
using Npgsql;

// Conexión a la base de datos
const string connString = "Host=localhost;Port=5432;Database=postgres;Username=postgres;Password=Tu_Contra";

await using var conn = new NpgsqlConnection(connString);
try
{
    await conn.OpenAsync();
}
catch (Exception ex)
{
    Console.WriteLine($"No se pudo conectar a PostgreSQL: {ex.Message}");
    return;
}

// Clasificaciones permitidas (igual que el CHECK de la tabla)
string[] clasificaciones = { "TP", "+7", "+13", "+16", "+18" };

// Menú de opciones
bool salir = false;
while (!salir)
{
    Console.Clear();
    Console.WriteLine("==============================");
    Console.WriteLine("        SISTEMA CINE");
    Console.WriteLine("==============================");
    Console.WriteLine(" 1. Listar películas");
    Console.WriteLine(" 2. Buscar películas por género");
    Console.WriteLine(" 3. Ver funciones (JOIN)");
    Console.WriteLine(" 4. Estadística: boletos e ingresos por película");
    Console.WriteLine(" 5. Agregar película");
    Console.WriteLine(" 6. Actualizar clasificación de una película");
    Console.WriteLine(" 7. Eliminar película");
    Console.WriteLine(" 0. Salir");
    Console.WriteLine("==============================");
    Console.Write("Seleccione una opción: ");

    string? opcion = Console.ReadLine();
    Console.WriteLine();

    try
    {
        switch (opcion)
        {
            case "1": await ListarPeliculas(); break;
            case "2": await BuscarPorGenero(); break;
            case "3": await VerFunciones(); break;
            case "4": await EstadisticaPorPelicula(); break;
            case "5": await AgregarPelicula(); break;
            case "6": await ActualizarClasificacion(); break;
            case "7": await EliminarPelicula(); break;
            case "0": salir = true; Console.WriteLine("¡Hasta luego!"); break;
            default: Console.WriteLine("Opción inválida."); break;
        }
    }
    catch (PostgresException ex)
    {
        Console.WriteLine($"Error de base de datos: {ex.MessageText}");
    }
    catch (Exception ex)
    {
        Console.WriteLine($"Error inesperado: {ex.Message}");
    }

    if (!salir)
    {
        Console.WriteLine("\nPresione una tecla para continuar...");
        Console.ReadKey();
    }
}


// 1. Listar películas
async Task ListarPeliculas()
{
    Console.WriteLine("--- Películas ---");
    await using var cmd = new NpgsqlCommand(
        "SELECT id, titulo, genero, duracion_min, clasificacion FROM peliculas ORDER BY id", conn);
    await using var reader = await cmd.ExecuteReaderAsync();
    while (await reader.ReadAsync())
    {
        Console.WriteLine($"{reader.GetInt32(0),3}. {reader.GetString(1),-28} {reader.GetString(2),-16} {reader.GetInt32(3),4} min  {reader.GetString(4)}");
    }
}

// 2. Buscar películas por género (consulta con parámetro)
async Task BuscarPorGenero()
{
    string genero = Pedir("Género: ");
    await using var cmd = new NpgsqlCommand(
        "SELECT titulo, duracion_min, clasificacion FROM peliculas WHERE genero ILIKE @genero ORDER BY titulo", conn);
    cmd.Parameters.AddWithValue("genero", genero);
    await using var reader = await cmd.ExecuteReaderAsync();

    int total = 0;
    while (await reader.ReadAsync())
    {
        Console.WriteLine($"- {reader.GetString(0),-28} {reader.GetInt32(1)} min  {reader.GetString(2)}");
        total++;
    }
    if (total == 0) Console.WriteLine("No hay películas de ese género.");
}

// 3. Ver funciones con película y sala (JOIN)
async Task VerFunciones()
{
    Console.WriteLine($"{"Película",-28} {"Sala",-8} {"Tipo",-5} {"Fecha y hora",-17} Precio");
    const string sql = """
        SELECT p.titulo, s.nombre AS sala, s.tipo, f.fecha_hora, f.precio
        FROM funciones f
        INNER JOIN peliculas p ON p.id = f.pelicula_id
        INNER JOIN salas s     ON s.id = f.sala_id
        ORDER BY f.fecha_hora
        """;
    await using var cmd = new NpgsqlCommand(sql, conn);
    await using var reader = await cmd.ExecuteReaderAsync();
    while (await reader.ReadAsync())
    {
        DateTime fecha = reader.GetDateTime(3);
        Console.WriteLine($"{reader.GetString(0),-28} {reader.GetString(1),-8} {reader.GetString(2),-5} {fecha:dd/MM/yyyy HH:mm}  RD$ {reader.GetDecimal(4):0.00}");
    }
}

// 4. Estadística: boletos vendidos e ingresos por película (COUNT, SUM, GROUP BY)
async Task EstadisticaPorPelicula()
{
    Console.WriteLine($"{"Película",-28} {"Boletos",-8} Ingresos");
    const string sql = """
        SELECT p.titulo, COUNT(b.id) AS boletos, COALESCE(SUM(b.precio_pagado), 0) AS ingresos
        FROM peliculas p
        LEFT JOIN funciones f ON f.pelicula_id = p.id
        LEFT JOIN boletos b   ON b.funcion_id = f.id
        GROUP BY p.titulo
        ORDER BY ingresos DESC
        """;
    await using var cmd = new NpgsqlCommand(sql, conn);
    await using var reader = await cmd.ExecuteReaderAsync();
    while (await reader.ReadAsync())
    {
        Console.WriteLine($"{reader.GetString(0),-28} {reader.GetInt64(1),-8} RD$ {reader.GetDecimal(2):0.00}");
    }
}

// 5. Agregar película (INSERT con parámetros)
async Task AgregarPelicula()
{
    string titulo = Pedir("Título: ");
    string genero = Pedir("Género: ");
    int duracion = PedirEntero("Duración (minutos): ");
    string clasificacion = PedirClasificacion();
    int anio = PedirEntero("Año de estreno: ");

    await using var cmd = new NpgsqlCommand(
        "INSERT INTO peliculas (titulo, genero, duracion_min, clasificacion, anio) " +
        "VALUES (@titulo, @genero, @duracion, @clasificacion, @anio) RETURNING id", conn);
    cmd.Parameters.AddWithValue("titulo", titulo);
    cmd.Parameters.AddWithValue("genero", genero);
    cmd.Parameters.AddWithValue("duracion", duracion);
    cmd.Parameters.AddWithValue("clasificacion", clasificacion);
    cmd.Parameters.AddWithValue("anio", anio);

    var id = await cmd.ExecuteScalarAsync();
    Console.WriteLine($"Película agregada con id {id}.");
}

// 6. Actualizar clasificación de una película (UPDATE con parámetros)
async Task ActualizarClasificacion()
{
    int id = PedirEntero("Id de la película: ");
    string clasificacion = PedirClasificacion();

    await using var cmd = new NpgsqlCommand(
        "UPDATE peliculas SET clasificacion = @clasificacion WHERE id = @id", conn);
    cmd.Parameters.AddWithValue("clasificacion", clasificacion);
    cmd.Parameters.AddWithValue("id", id);

    int filas = await cmd.ExecuteNonQueryAsync();
    Console.WriteLine(filas > 0 ? "Clasificación actualizada." : "No existe una película con ese id.");
}

// 7. Eliminar película con confirmación (DELETE con parámetros)
async Task EliminarPelicula()
{
    int id = PedirEntero("Id de la película a eliminar: ");
    Console.WriteLine("Aviso: también se eliminarán sus funciones y boletos.");
    if (Pedir("¿Seguro? (s/n): ").ToLower() != "s")
    {
        Console.WriteLine("Cancelado.");
        return;
    }

    await using var cmd = new NpgsqlCommand("DELETE FROM peliculas WHERE id = @id", conn);
    cmd.Parameters.AddWithValue("id", id);

    int filas = await cmd.ExecuteNonQueryAsync();
    Console.WriteLine(filas > 0 ? "Película eliminada." : "No existe una película con ese id.");
}

// Leer datos del usuario

string Pedir(string mensaje)
{
    while (true)
    {
        Console.Write(mensaje);
        string? valor = Console.ReadLine()?.Trim();
        if (!string.IsNullOrEmpty(valor)) return valor;
        Console.WriteLine("El valor no puede estar vacío.");
    }
}

int PedirEntero(string mensaje)
{
    while (true)
    {
        if (int.TryParse(Pedir(mensaje), out int numero) && numero > 0) return numero;
        Console.WriteLine("Debe ser un número entero mayor que 0.");
    }
}

string PedirClasificacion()
{
    while (true)
    {
        string valor = Pedir($"Clasificación ({string.Join(", ", clasificaciones)}): ");
        if (Array.Exists(clasificaciones, c => c == valor)) return valor;
        Console.WriteLine("Clasificación inválida.");
    }
}
