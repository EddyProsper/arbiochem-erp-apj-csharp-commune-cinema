package cinema;

import bean.ClassEtat;
import java.sql.Connection;
import java.sql.ResultSet;
import java.sql.Statement;

/** Base APJ commune aux objets persistants du module cin\u00E9ma. */
public abstract class CinemaObjet extends ClassEtat {
    protected String id;

    public String getId() { return id; }
    public void setId(String id) { this.id = id; }

    @Override
    public String getTuppleID() { return id; }

    @Override
    public String getAttributIDName() { return "id"; }

    protected String prochainId(Connection c, String sequence, String prefix) throws Exception {
        try (Statement s = c.createStatement();
             ResultSet r = s.executeQuery("select " + sequence + ".nextval from dual")) {
            r.next();
            return prefix + String.format("%06d", r.getLong(1));
        }
    }
}
