using System;

public interface Matrix
{
    int GetIJ(int i, int j);
    
    int Rows { get; }
    int Cols { get; }
}

public class MatrixImpl : Matrix
{
    private readonly int[,] _data;

    public MatrixImpl(int rows, int cols)
    {
        _data = new int[rows, cols];
    }

    public void Set(int i, int j, int val) => _data[i, j] = val;
    
    public int GetIJ(int i, int j) => _data[i, j];
    
    public int Rows => _data.GetLength(0);
    public int Cols => _data.GetLength(1);

    
    public static Matrix operator +(MatrixImpl m1, MatrixImpl m2) 
        => new Sum(m1, m2);

    public static Matrix operator +(MatrixImpl m1, Matrix m2) 
        => new Sum(m1, m2);

    public static Matrix operator +(Matrix m1, MatrixImpl m2) 
        => new Sum(m1, m2);

    
    public static Matrix operator *(MatrixImpl m1, MatrixImpl m2) 
        => new Mult(m1, m2);

    public static Matrix operator *(MatrixImpl m1, Matrix m2) 
        => new Mult(m1, m2);

    public static Matrix operator *(Matrix m1, MatrixImpl m2) 
        => new Mult(m1, m2);
}

public class Sum : Matrix
{
    private readonly Matrix _add1;
    private readonly Matrix _add2;

    public Sum(Matrix a1, Matrix a2)
    {       
        _add1 = a1;
        _add2 = a2;
    }

    public int GetIJ(int i, int j) => _add1.GetIJ(i, j) + _add2.GetIJ(i, j);

    public int Rows => _add1.Rows;
    public int Cols => _add1.Cols;

    public Row this[int i] => new Row(this, i);

    public static Matrix operator +(Sum s1, Matrix m2) => new Sum(s1, m2);    
}

public class Mult : Matrix
{
    private readonly Matrix _mul1;
    private readonly Matrix _mul2;

    public Mult(Matrix a1, Matrix a2)
    {            
        _mul1 = a1;
        _mul2 = a2;
    }

    public int GetIJ(int i, int j)
    {
        int sum = 0;
        for (int k = 0; k < _mul1.Cols; k++)
        {
            sum += _mul1.GetIJ(i, k) * _mul2.GetIJ(k, j);
        }
        return sum;
    }

    public int Rows => _mul1.Rows;
    public int Cols => _mul2.Cols;

    public Row this[int i] => new Row(this, i);

    public static Matrix operator *(Mult m1, Matrix m2) => new Mult(m1, m2);
}

public class Row
{
    private readonly Matrix _matrix;
    private readonly int _rowIndex;

    public Row(Matrix matrix, int rowIndex)
    {
        _matrix = matrix;
        _rowIndex = rowIndex;
    }

    public int this[int colIndex] => _matrix.GetIJ(_rowIndex, colIndex);
}

public class Program
{
    public static void Main()
    {
        var A = new MatrixImpl(2, 2);
        A.Set(0, 0, 1); A.Set(0, 1, 2);
        A.Set(1, 0, 3); A.Set(1, 1, 4);

        var B = new MatrixImpl(2, 2);
        B.Set(0, 0, 5); B.Set(0, 1, 6);
        B.Set(1, 0, 7); B.Set(1, 1, 8);

        var C = new MatrixImpl(2, 2);
        C.Set(0, 0, 2); C.Set(0, 1, 3);
        C.Set(1, 0, 5); C.Set(1, 1, 9);
        Matrix result = A + B; 
        result = A * B;
        
        Matrix chainResult;
        chainResult = A + B + C;
        chainResult = A + (B + C);
        
        chainResult = A * B * C;
        chainResult = A * (B * C);

        chainResult = A * B + C;
        chainResult = A * (B + C);

        chainResult = A + B * C;
        chainResult = A + (B * C);
    }
}