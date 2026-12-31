const dispositions = [
  'form-data;name="a"',
  "form-data; name=a",
  'Form-Data ; charset=x; NAME="a" ;',
  'form-data; filename=f.txt; name="a;b"',
  "form-data; filename=f.txt",
  'attachment; name="a"',
  'form-data; name="a" b',
];
(async () => {
  for (const disposition of dispositions) {
    const response = new Response(`--b \t\r\nContent-Disposition: ${disposition}\r\n\r\nv\r\n--b--\r\n`,
      { headers: { "Content-Type": "multipart/form-data; boundary=b" } });
    try {
      const [[name, value]] = [...await response.formData()];
      console.log(`${disposition}: ${name}=${value instanceof File ? `File ${value.name}` : value}`);
    } catch (error) {
      console.log(`${disposition}: ${error.constructor.name}`);
    }
  }
})();
